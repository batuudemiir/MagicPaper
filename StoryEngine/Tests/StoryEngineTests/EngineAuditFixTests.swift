import XCTest
@testable import StoryEngine

/// Motor denetiminin (3 Aralık 2026) karar istemeyen bulgularına karşı
/// korumalar: kapak adı büyük harfi, ince *l*, yabancı ad ünlüleri, küçük
/// harfle girilen ad ve aynı masalda iki kez okunan cümle.
final class EngineAuditFixTests: XCTestCase {

    private static let catalog = Result { try ContentCatalogLoader().load().catalog }

    private func catalog() throws -> ContentCatalog { try Self.catalog.get() }

    // MARK: - 0.2 Kapak adı

    /// Her nesnenin kapak adı, kelime kelime büyük harfle başlar. Eskiden 22
    /// nesnenin 20'sinde kapak adı yoktu ve başlığa iç ad giriyordu:
    /// "Eski haritayı Aramak", "Yeliz ve parlayan kristal".
    func testEveryObjectHasACoverReadyTitleName() throws {
        var bad: [String] = []
        for object in try catalog().objects {
            let words = object.titleName.split(whereSeparator: { $0 == " " || $0 == "-" })
            if words.isEmpty || words.contains(where: { $0.first?.isLowercase ?? true }) {
                bad.append("\(object.id.rawValue): \(object.titleName)")
            }
        }
        XCTAssertEqual(bad, [], "Kapak adı küçük harfle başlayan kelime içeriyor.")
    }

    func testTitlesNeverCarryALowercaseDiscovery() throws {
        let catalog = try catalog()
        let names = catalog.objects.map(\.name)
        var broken: [String] = []
        for band in AgeBandResolver.bands {
            for mode in StoryMode.allCases {
                for i in 1...25 {
                    let intent = OfflineStoryIntent(childName: "Yeliz", seed: "baslik-\(i)",
                                                     mode: mode, ageBand: band)
                    let story = try OfflineStoryComposer().compose(catalog: catalog, intent: intent)
                    if names.contains(where: { story.title.contains($0) }) { broken.append(story.title) }
                }
            }
        }
        XCTAssertEqual(broken, [])
    }

    // MARK: - 0.3 Ünlü uyumu ve adlar

    private func common(_ text: String, _ value: TurkishCase) -> String {
        TurkishGrammar.inflect(TurkishNoun(text, isProperNoun: false), into: value)
    }

    private func proper(_ text: String, _ value: TurkishCase) -> String {
        TurkishGrammar.inflect(TurkishNoun(text, isProperNoun: true), into: value)
    }

    func testPalatalLCommonNounsTakeFrontSuffixes() {
        XCTAssertEqual(common("parlayan kristal", .genitive), "parlayan kristalin")
        XCTAssertEqual(common("parlayan kristal", .dative), "parlayan kristale")
        XCTAssertEqual(common("kristal", .locative), "kristalde")
        XCTAssertEqual(common("Parlayan Kristal", .genitive), "Parlayan Kristalin")
        XCTAssertEqual(common("rol", .accusative), "rolü", "Yuvarlaklık korunur.")
        XCTAssertEqual(common("sembol", .genitive), "sembolün")
        // Liste dışı kelimeler eskisi gibi.
        XCTAssertEqual(common("kartal", .dative), "kartala")
        XCTAssertEqual(common("masal", .genitive), "masalın")
        XCTAssertEqual(proper("Kemal", .dative), "Kemal'e")
        XCTAssertEqual(proper("Kartal", .dative), "Kartal'a")
        XCTAssertEqual(proper("Kristal", .dative), "Kristal'e")
    }

    func testMarkedVowelsInForeignNamesCount() {
        XCTAssertEqual(proper("Zoë", .dative), "Zoë'ye")
        XCTAssertEqual(proper("Zoë", .genitive), "Zoë'nin")
        XCTAssertEqual(proper("René", .accusative), "René'yi")
        XCTAssertEqual(proper("José", .dative), "José'ye")
        XCTAssertEqual(proper("Anaïs", .dative), "Anaïs'e")
        XCTAssertEqual(proper("Zoe", .dative), "Zoe'ye")
    }

    func testDisplayNameCapitalisesByTurkishRules() {
        XCTAssertEqual(TurkishGrammar.displayName("irem"), "İrem")
        XCTAssertEqual(TurkishGrammar.displayName("ışıl"), "Işıl")
        XCTAssertEqual(TurkishGrammar.displayName("elif-su"), "Elif-Su")
        XCTAssertEqual(TurkishGrammar.displayName("ayşe nur"), "Ayşe Nur")
        XCTAssertEqual(TurkishGrammar.displayName("IŞIL"), "IŞIL")
        XCTAssertEqual(TurkishGrammar.displayName("Yeliz"), "Yeliz")
        XCTAssertEqual(TurkishGrammar.displayName("McKenzie"), "McKenzie")
    }

    func testALowercaseNameIsWrittenCapitalisedInTheStory() throws {
        let catalog = try catalog()
        for mode in StoryMode.allCases {
            let story = try OfflineStoryComposer().compose(
                catalog: catalog, intent: OfflineStoryIntent(childName: "irem", seed: "ad-\(mode.rawValue)", mode: mode))
            let text = ([story.title] + story.pages.map(\.text)).joined(separator: " ")
            XCTAssertTrue(text.contains("İrem"), "\(mode): \(text.prefix(200))")
            XCTAssertNil(text.range(of: #"(^|[^\p{L}])irem"#, options: .regularExpression),
                         "\(mode): \(text.prefix(200))")
        }
    }

    // MARK: - 0.4 Masal içinde aynı cümle

    /// 2.400 masalın 24'ünde bir cümle iki kez geçiyordu
    /// (`bp_sports_tryagain_001`: "Kolay olacağını sanmıştı Yeliz").
    /// Nakarat bilerek tekrarlanır; sayılmaz.
    func testNoSentenceIsReadTwiceInOneStory() throws {
        let catalog = try catalog()
        var repeats: [String] = []
        for band in AgeBandResolver.bands {
            for mode in StoryMode.allCases {
                for safety in [nil, ContentSafety.mostProtective] {
                    for i in 1...100 {
                        let intent = OfflineStoryIntent(childName: "Yeliz", seed: "audit-\(i)",
                                                         mode: mode, ageBand: band, safety: safety)
                        let story = try OfflineStoryComposer().compose(catalog: catalog, intent: intent)
                        var seen = Set<String>()
                        for page in story.pages {
                            var text = page.text
                            if let refrain = page.refrain { text = text.replacingOccurrences(of: refrain, with: "") }
                            for sentence in Self.sentences(text) where sentence.split(separator: " ").count > 3 {
                                if !seen.insert(sentence).inserted {
                                    repeats.append("\(band) \(mode.rawValue) audit-\(i) \(story.blueprintID.rawValue): \(sentence)")
                                }
                            }
                        }
                    }
                }
            }
        }
        XCTAssertEqual(repeats, [], "\(repeats.count) tekrar")
    }

    private static func sentences(_ text: String) -> [String] {
        text.split(whereSeparator: { ".!?\n…".contains($0) })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
}
