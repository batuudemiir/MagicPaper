import XCTest

/// Faz 0 korkuluğu (`docs/STARTUP_PLANI.md`): Apple'ın erişilebilirlik denetimi her
/// ana ekranda. Etiket eksiği, küçük dokunma alanı, kesilen yazı ve kontrast
/// sorunları burada yakalanır. Örnek veriyi `MPDebugLaunch` kurar (yalnızca DEBUG).
/// Denetim yalnızca o an ekranda görünen bölümü tarar.
///
/// Kontrast dışarıda: piksel ölçümü resim, cam çubuk ve kaydırma kenarında kararsız
/// (düz zemindeki başlık bir koşuda kalıp ötekinde geçti). Otomatik kontrast testi
/// henüz yok.
@MainActor
final class AccessibilityAuditTests: XCTestCase {

    override func setUp() {
        continueAfterFailure = true
    }

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-mpDemo", "YES", "-mpDemoLibrary", "YES", "-mp_approveBeforeShow", "NO",
                               "-lastFreeTextStoryDate", "<date>2000-01-01T00:00:00Z</date>"] + arguments
        app.launch()
        return app
    }

    /// Rapor yalnızca türü söyler; öğeyi de günlüğe yazar ki sorun bulunabilsin.
    private func audit(_ app: XCUIApplication,
                       types: XCUIAccessibilityAuditType = XCUIAccessibilityAuditType.all.subtracting(.contrast)) throws {
        try app.performAccessibilityAudit(for: types) { issue in
            let element = issue.element
            if Self.isKnownFalseAlarm(issue, element: element) { return true }
            print("AUDIT | \(self.name) | \(issue.compactDescription) | \(element?.label ?? "-") | \(element?.frame ?? .zero)")
            return false
        }
    }

    /// Burada elenen her tür için gerekçe var; yenisi eklenmeden önce gerçekten
    /// yanlış alarm olduğu ölçülür.
    private static func isKnownFalseAlarm(_ issue: XCUIAccessibilityAuditIssue, element: XCUIElement?) -> Bool {
        switch issue.auditType {
        case .hitRegion:
            // Sayfa noktaları ve adım göstergesi yalnızca bilgi verir, dokunulmaz.
            return element?.elementType == .other
        case .dynamicType, .textClipped:
            // `HomeStatLine`, sığmazsa alt alta düşen `ViewThatFits`; denetim bunu sezemiyor.
            // Arama kutusu sistemin `TextField`'ı.
            // "Yarım" kapak rozeti bilerek `xxLarge` ile sınırlı: kapağın üstüne oturur.
            // Alt çubuğun yazısı bilerek `xLarge` ile sınırlı; büyük yazıda basılı
            // tutunca büyük içerik görünümü açılır (`accessibilityShowsLargeContentViewer`),
            // sistemin sekme çubuğu gibi.
            // Denetim sekmenin içindeki yazıyı raporluyor, kimliği değil: çubuğun
            // satırındaki dört sekme adı da aynı gerekçeyle elenir.
            if element?.identifier.hasPrefix("kidTab.") == true { return true }
            // Kapağın üstündeki ad kapak resminin parçası: boyu kapağın boyuna bağlı,
            // erişilebilirlikten gizli; okunacak ad kartın etiketinde (11 Aralık).
            if element?.identifier == "bookCover.title" { return true }
            // Tepedeki sahnenin adları ve gün harfleri çizimin parçası; büyük yazıda aynı
            // bilgi hemen altında tam boyda yazar (24 Aralık).
            if element?.identifier == "roomScene.label" { return true }
            let frame = element?.frame ?? .zero
            if ["Ana sayfa", "Masallar", "Kitaplık", "Profil"].contains(element?.label ?? ""), frame.minY > 780 { return true }
            // Kaydırma kenarında, yüzen çubuğun altında kalan satır "kesik" ölçülür.
            if issue.auditType == .textClipped, frame.maxY > 790 { return true }
            let label = element?.label ?? ""
            return label.hasSuffix("yıldız") || label.hasSuffix("üst üste") || label == "·" || label == "Yarım"
                || element?.elementType == .textField
        default:
            return false
        }
    }

    private func auditKidTab(_ tab: String, types: XCUIAccessibilityAuditType = XCUIAccessibilityAuditType.all.subtracting(.contrast),
                             file: StaticString = #filePath, line: UInt = #line) throws {
        let app = launch(["-mpStartTab", tab])
        XCTAssertTrue(app.kidTab("Ana sayfa").waitForExistence(timeout: 15), file: file, line: line)
        try audit(app, types: types)
    }

    private func auditParentTab(_ tab: String, file: StaticString = #filePath, line: UInt = #line) throws {
        let app = launch(["-mpStartParent", "YES", "-mpParentTab", tab])
        // Kök sayfada "Çocuk modu", alt sayfada (Güvenlik, Ayarlar; 14 Kasım) "Geri" görünür.
        let ready = app.buttons.matching(NSPredicate(format: "label IN %@", ["Çocuk modu", "Geri"])).firstMatch
        XCTAssertTrue(ready.waitForExistence(timeout: 15), file: file, line: line)
        // Oda kayarak açılır; hareket halindeki yazı "kesik" ölçülüyor.
        Thread.sleep(forTimeInterval: 1)
        try audit(app)
    }

    func testAuditHome() throws { try auditKidTab("home") }
    func testAuditMasallar() throws { try auditKidTab("gunluk") }
    func testAuditLibrary() throws { try auditKidTab("library") }
    func testAuditProfile() throws { try auditKidTab("corner") }

    func testAuditParentOverview() throws { try auditParentTab("overview") }
    func testAuditParentSafety() throws { try auditParentTab("safety") }
    func testAuditParentSettings() throws { try auditParentTab("settings") }

    /// Ebeveyn odası açıkken arkadaki çocuk ekranı VoiceOver'a kapalı olmalı. Bugün
    /// `accessibilityHidden`, `isModal` ve `opacity` XCUITest ağacından düşürmüyor.
    /// Gerçek VoiceOver davranışı cihazda henüz denenmedi. Düzelince bu test hata
    /// verir: `XCTExpectFailure` satırını kaldır.
    func testParentRoomHidesKidScreen() {
        XCTExpectFailure("Ebeveyn odasında çocuk öğeleri erişilebilirlik ağacında duruyor")
        let app = launch(["-mpStartTab", "home", "-mpStartParent", "YES"])
        XCTAssertTrue(app.buttons["Çocuk modu"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["Masal yaz"].exists)
        XCTAssertFalse(app.staticTexts["Maceraya çıkalım"].exists)
    }

    func testMasallarAtLargestTextSize() throws {
        let app = launch(["-mpStartTab", "gunluk", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        XCTAssertTrue(app.buttons["Masal ara"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Masallar"].exists)
        try audit(app, types: [.dynamicType, .textClipped])
    }

    func testAuditCreateFlow() throws {
        let app = launch(["-mpStartTab", "home"])
        let create = app.kidTab("Masal yaz")
        XCTAssertTrue(create.waitForExistence(timeout: 15))
        create.tap()
        XCTAssertTrue(app.buttons["Kapat"].waitForExistence(timeout: 10))
        try audit(app)
    }
}
