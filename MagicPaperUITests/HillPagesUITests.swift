import XCTest

/// Tepe dünyasındaki sekiz sayfa (26 Aralık 2026): menünün beş sayfası, Masallar, Kitaplık ve
/// Profil. Örnek çocukla açılır (`-mpDemoWorld`), her ekran rapora eklenir. Boş hâller önce
/// koşar: klasiklerin ilerlemesi bütün çocuklarındır.
@MainActor
final class HillPagesUITests: XCTestCase {

    private static let menuPages = [("stickers", "Çıkartma albümüm"), ("storyMap", "Masal haritam"),
                                    ("newWords", "Yeni kelimelerim"), ("family", "Masal ailem")]
    private static let tabs = [("gunluk", "Masallar"), ("library", "Kitaplık"), ("corner", "Profil")]
    private static let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() { continueAfterFailure = true }

    private func open(_ world: String, _ arguments: [String], phase: String = "gunduz", title: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-mpDemo", "YES", "-mpDemoWorld", world, "-mpHomeScene", phase] + arguments
        app.launch()
        XCTAssertTrue(app.staticTexts[title].firstMatch.waitForExistence(timeout: 40), "\(title) açılmadı")
        sleep(3)
        return app
    }

    private func snap(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func eachPage(_ world: String, phase: String = "gunduz", extra: [String] = [], _ visit: (String, XCUIApplication) -> Void) {
        var pages = Self.menuPages.map { ($0.0, ["-mpOpenKidPage", $0.0], $0.1) }
        pages.insert(("journey", ["-mpOpenJourney", "YES"], "Okuma yolculuğum"), at: 0)
        pages += Self.tabs.map { ($0.0, ["-mpStartTab", $0.0], $0.1) }
        for (name, arguments, title) in pages {
            let app = open(world, arguments + extra, phase: phase, title: title)
            visit(name, app)
            app.terminate()
        }
    }

    func testAFirstDayPages() {
        eachPage("empty") { name, _ in snap("bos-\(name)") }
    }

    func testBFullPagesAndTheirLists() {
        eachPage("full") { name, app in
            snap("dolu-\(name)")
            app.swipeUp(velocity: .slow)
            sleep(1)
            snap("dolu-\(name)-asagi")
        }
    }

    func testCNightPages() {
        eachPage("full", phase: "gece") { name, _ in snap("gece-\(name)") }
    }

    func testDLargestTextPages() {
        eachPage("full", extra: Self.largest) { name, app in
            snap("buyuk-\(name)")
            app.swipeUp(velocity: .slow)
            sleep(1)
            snap("buyuk-\(name)-asagi")
        }
    }

    func testEThePictureOpensTheEasel() {
        let app = open("full", ["-mpStartTab", "corner"], title: "Profil")
        let picture = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Defne,")).firstMatch
        XCTAssertTrue(picture.waitForExistence(timeout: 5))
        picture.tap()
        XCTAssertTrue(app.staticTexts["Profilini düzenle"].firstMatch.waitForExistence(timeout: 10))
        sleep(2)
        snap("resim-secme")
    }

    func testFTheDoorGrowsIntoTheGate() {
        let app = open("full", ["-mpStartTab", "corner"], title: "Profil")
        let door = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Büyükler için")).firstMatch
        XCTAssertTrue(door.waitForExistence(timeout: 5))
        door.tap()
        snap("kapi-buyuyor")
        sleep(3)
        snap("kapi")
    }

    func testGASceneTapSpeaks() {
        for (name, label) in [("newWords", "fener"), ("family", "Pamuk"), ("storyMap", "Orman")] {
            guard let title = Self.menuPages.first(where: { $0.0 == name })?.1 else { continue }
            let app = open("full", ["-mpOpenKidPage", name], title: title)
            let target = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", label)).firstMatch
            if target.waitForExistence(timeout: 5) { target.tap() }
            sleep(1)
            snap("dokununca-\(name)")
            app.terminate()
        }
    }
}
