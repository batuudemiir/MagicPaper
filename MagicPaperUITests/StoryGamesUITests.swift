import XCTest

/// Masal sonu oyunları (29 Aralık 2026): her oyun örnek masal sonunda karttan açılır, çocuk gibi
/// dokunarak sonuna kadar oynanır, ekranları rapora eklenir. Dokunuş boşa giderse yardım bitirir.
@MainActor
final class StoryGamesUITests: XCTestCase {

    private static let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
    private static let home = "Ana sayfaya dön"

    override func setUp() { continueAfterFailure = true }
    override func tearDown() { XCUIDevice.shared.orientation = .portrait }

    func testBells() { play("bells") { app in
        let low = "Büyük zil, kalın sesli", mid = "Orta zil", high = "Küçük zil, ince sesli"
        for tune in [[low, high], [low, mid, high], [high, mid, low, mid]] {
            guard self.waitForText("Sen çal", in: app) else { return }
            tune.forEach { app.buttons[$0].tap() }
            self.snap("bells-ezgi\(tune.count)")
            // Eski "Sıra sende." gitmeden sıradaki ezgi beklenmez.
            _ = self.wait(20) { !app.descendants(matching: .any)["Sıra sende."].exists }
        }
        guard self.waitForText("Senin ezgin", in: app) else { return }
        for name in [low, mid, high, high, mid, low] { app.buttons[name].tap() }
    } }

    func testShadow() { play("shadow") { app in
        for lamp in [0.93, 0.31] {
            let to = self.point(141, 512 - 80 * lamp, in: app)
            self.point(141, 476, in: app).press(forDuration: 0.1, thenDragTo: to)
            sleep(1)
            self.snap("shadow-\(lamp)")
            sleep(8)
        }
    } }

    func testTwoSides() { play("twoSides") { app in
        self.tap("Soldan bak", in: app)
        sleep(3)
        self.snap("twoSides-sol")
        self.tap("Sağdan bak", in: app)
        guard app.buttons["İki resmi birleştir"].waitForExistence(timeout: 20) else { return }
        sleep(1)
        self.snap("twoSides-kartlar")
        self.tap("İki resmi birleştir", in: app)
    } }

    func testSteps() { play("steps") { app in
        for name in ["Yakın taşa bas", "Orta taşa bas", "Uzak taşa bas", "Yakın taşa bas"] {
            self.tap(name, in: app)
            sleep(1)
            self.snap("steps-\(name)")
        }
    } }

    func testRetrace() { play("retrace") { app in
        for i in 1...3 {
            self.tap("Sıradaki işarete yürü", in: app)
            sleep(2)
            self.snap("retrace-gidis\(i)")
        }
        self.tap("Tabelanın yolu", in: app, timeout: 30)
        sleep(4)
        self.snap("retrace-donus")
        self.tap("Yuvarlak taşın yolu", in: app)
        self.tap("Çatallı kökün yolu", in: app, timeout: 30)
    } }

    func testButterfly() { play("butterfly") { app in
        self.point(70, 170, in: app).press(forDuration: 0.1, thenDragTo: self.point(105, 215, in: app))
        self.point(152, 468, in: app).tap()
        self.point(90, 285, in: app).tap()
        self.snap("butterfly-boya")
        self.tap("Katla", in: app)
        guard app.buttons["Uçur"].waitForExistence(timeout: 15) else { return }
        sleep(1)
        self.snap("butterfly-katlandi")
        self.tap("Uçur", in: app)
        sleep(1)
        self.snap("butterfly-ucuyor")
    } }

    func testSharing() { play("sharing") { app in
        let seats = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "böğürtlen"))
        guard seats.firstMatch.waitForExistence(timeout: 15) else { return }
        for i in 0..<6 { seats.element(boundBy: i % 3).tap() }
        self.snap("sharing-uc")
        sleep(6)
        guard self.wait(20, { seats.count == 4 }) else { return }
        sleep(2)
        self.snap("sharing-misafir")
        for i in 0..<4 { seats.element(boundBy: i).tap() }
        self.snap("sharing-dort")
    } }

    func testOrder() { play("order") { app in
        let sentences = ["Rüzgâr uçurtmayı dala taktı.", "Hava kararınca feneri yaktılar.", "Zil çaldı, herkes eve döndü."]
        self.tap(sentences[1], in: app)
        self.tap(sentences[0], in: app)
        self.tap(sentences[2], in: app)
        sleep(1)
        self.snap("order-karisti")
        sleep(6)
        self.tap(sentences[0], in: app)
        self.tap(sentences[1], in: app)
        sleep(2)
        self.snap("order-dizildi")
    } }

    func testSyllables() { play("syllables") { app in
        for word in [["fe", "ner"], ["pu", "su", "la"]] {
            for syllable in word { self.tap(syllable, in: app, timeout: 30) }
            sleep(1)
            self.snap("syllables-\(word.joined())")
            sleep(3)
            self.snap("syllables-\(word.joined())-gecis")
        }
    } }

    func testStars() {
        let app = launch("stars")
        let star = app.buttons["Uyanık yıldız. Uyut"]
        XCTAssertTrue(star.firstMatch.waitForExistence(timeout: 30), "yıldızlar yok")
        sleep(2)
        snap("stars-1")
        for i in 0..<5 {
            guard star.firstMatch.exists else { break }
            star.firstMatch.tap()
            if i == 1 { sleep(1); snap("stars-2") }
        }
        XCTAssertTrue(app.staticTexts["Beş yıldız da uyudu."].waitForExistence(timeout: 20), "yıldızlar uyumadı")
        sleep(1)
        snap("stars-3")
        XCTAssertTrue(app.buttons["İyi geceler"].isHittable)
    }

    /// En büyük yazı, yatay ekran ve Hareketi Azalt: yalnızca açılış ekranları.
    func testLargestTextOpenings() { openings(Self.largest, name: "buyuk", games: ["bells", "order", "sharing", "syllables", "shadow", "stars"]) }

    func testLandscapeOpenings() {
        XCUIDevice.shared.orientation = .landscapeLeft
        openings([], name: "yatay", games: ["bells", "butterfly", "order", "sharing", "syllables", "stars"])
    }

    // MARK: - Ortak

    private func launch(_ game: String, _ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-mpDemo", "YES", "-mpRagiStudio", "YES", "-mpRagiEnding", "YES",
                               "-mpEndingGame", game, "-mpEndingFriend", "tarcin"] + extra
        app.launch()
        return app
    }

    private func open(_ game: String, _ extra: [String] = []) -> XCUIApplication? {
        let app = launch(game, extra)
        let card = app.buttons["story-game-card"]
        guard card.waitForExistence(timeout: 60) else {
            snap("\(game)-kart-yok")
            XCTFail("\(game): kart gelmedi")
            return nil
        }
        // Kazanılanlar sırayla gelir; kart yerine oturana kadar dokunulmaz.
        _ = wait(20) { card.isHittable && app.buttons[Self.home].isHittable }
        sleep(2)
        card.tap()
        let opened = wait(10) { !card.exists }
        if !opened { card.tap() }
        XCTAssertTrue(opened || wait(10) { !card.exists }, "\(game): oyun açılmadı")
        sleep(2)
        snap("\(game)-acilis")
        return app
    }

    private func play(_ game: String, _ moves: (XCUIApplication) -> Void) {
        guard let app = open(game) else { return }
        moves(app)
        // Yardım 24 saniyede bir işi kendi yapar; en uzun oyun da böyle biter.
        let done = app.buttons[Self.home].waitForExistence(timeout: 150)
        sleep(2)
        snap("\(game)-bitis")
        XCTAssertTrue(done, "\(game): oyun bitmedi")
    }

    private func openings(_ extra: [String], name: String, games: [String]) {
        for game in games {
            if game == "stars" {
                let app = launch(game, extra)
                _ = app.buttons["Uyanık yıldız. Uyut"].firstMatch.waitForExistence(timeout: 30)
                sleep(3)
                snap("\(name)-\(game)")
                app.terminate()
            } else if let app = open(game, extra) {
                snap("\(name)-\(game)")
                app.terminate()
            }
        }
    }

    private func tap(_ label: String, in app: XCUIApplication, timeout: TimeInterval = 15) {
        let button = app.buttons[label].firstMatch
        guard button.waitForExistence(timeout: timeout) else { return XCTFail("\(label) yok") }
        button.tap()
    }

    /// Oyunun birimiyle ekrandaki nokta (`StoryGameSpace`).
    private func point(_ x: Double, _ y: Double, in app: XCUIApplication) -> XCUICoordinate {
        let size = app.windows.firstMatch.frame.size, unit = min(size.width / 282, size.height / 582)
        return app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: (size.width - 282 * unit) / 2 + x * unit, dy: (size.height - 582 * unit) / 2 + y * unit))
    }

    /// Alt yazı ekran okuyucuya kapalı: sıranın çocukta olduğu balondan anlaşılır.
    private func waitForText(_ caption: String, in app: XCUIApplication) -> Bool {
        let line = caption == "Sen çal" ? "Sıra sende." : "Dört sesi de aklında tuttun. Şimdi sen uydur, ben dinleyeyim."
        let found = wait(40) { app.descendants(matching: .any)[line].exists }
        XCTAssertTrue(found, "\(line) söylenmedi")
        return found
    }

    private func wait(_ seconds: Int, _ ready: () -> Bool) -> Bool {
        for _ in 0..<(seconds * 2) {
            if ready() { return true }
            usleep(500_000)
        }
        return ready()
    }

    private func snap(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
