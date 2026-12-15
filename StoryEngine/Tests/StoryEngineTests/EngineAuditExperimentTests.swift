import Foundation
import XCTest
@testable import StoryEngine

/// Motor denetimi deneyi (3 Aralık 2026).
///
/// Bir test değil, ölçüm aracı: hiçbir eşiği yok, yalnızca motorun bugünkü
/// çıktısını bir JSON dosyasına döker ki çeşitlilik, tekrar, dil ve hız
/// sorularına uygulamanın gerçekten yaptığı çağrılarla cevap verilsin.
///
/// Varsayılan olarak atlanır. Çalıştırmak için:
///
///     MP_AUDIT_OUT=/tmp/motor-denetimi.json \
///       swift test --filter EngineAuditExperimentTests
///
/// Uygulamanın yaptığını taklit eden noktalar: ebeveyn ayarı varsayılanı
/// `.mostProtective`, geçmiş penceresi `SelectionScoring.historyWindow`,
/// çocuğun bütün başlıkları (8 Aralık 2026'dan önce son 12; eski davranışı
/// ölçmek için `MP_AUDIT_TITLE_MEMORY=12`), temiz olmayan taslakta üç deneme
/// (`OfflineStoryService`).
final class EngineAuditExperimentTests: XCTestCase {

    /// Uygulamadaki `StoryGenerationManager.titleMemory` ile aynı.
    private static let titleMemory =
        Int(ProcessInfo.processInfo.environment["MP_AUDIT_TITLE_MEMORY"] ?? "") ?? 1_000

    private static let names = [
        "İrem", "Deniz", "Ali", "Ayşe", "Öykü", "Ümit", "Can", "Ece", "Burak", "Berk",
        "Ahmet", "Kemal", "Hilal", "Nihâl", "Işıl", "IŞIL", "irem", "Ela Nur", "Ayşe Nur",
        "Mehmet Ali", "Elif-Su", "Mia", "Leo", "Lynn", "Jack", "Zoë", "Defne", "Alp",
        "Nur", "Göktuğ", "Çağrı", "Şule", "Yiğit", "Su", "Ozan", "Umut", "Aras", "Pınar",
        "Kuzey", "Asya"
    ]

    func testDumpEngineAudit() throws {
        guard let out = ProcessInfo.processInfo.environment["MP_AUDIT_OUT"], !out.isEmpty else {
            throw XCTSkip("MP_AUDIT_OUT verilmedi; denetim dökümü atlandı")
        }

        var loadMillis: [Double] = []
        var catalog: ContentCatalog!
        for _ in 0..<3 {
            let start = Date()
            catalog = try ContentCatalogLoader().load().catalog
            loadMillis.append(Date().timeIntervalSince(start) * 1000)
        }
        let mechanismOf = Dictionary(catalog.blueprints.map { ($0.id, $0.mechanismKey) },
                                     uniquingKeysWith: { a, _ in a })
        let composer = OfflineStoryComposer()

        func record(_ s: ComposedStory, millis: Double) -> [String: Any] {
            [
                "title": s.title,
                "blueprint": s.blueprintID.rawValue,
                "mechanism": mechanismOf[s.blueprintID] ?? "?",
                "family": s.family.map { String(describing: $0) } ?? "",
                "setting": s.content.setting.id.rawValue,
                "companion": s.content.companion.id.rawValue,
                "discovery": s.content.discovery.id.rawValue,
                "castRole": s.content.castRole.map { String(describing: $0) } ?? "",
                "hasFact": s.fact != nil,
                "fingerprint": s.fingerprint,
                "isClean": s.isClean,
                "millis": millis,
                "pages": s.pages.map { p -> [String: Any] in
                    [
                        "n": p.pageNumber,
                        "role": String(describing: p.role),
                        "beats": p.beats.map { String(describing: $0) },
                        "text": p.text,
                        "variants": p.variantIDs.map(\.rawValue),
                        "missing": p.missingSlots,
                        "badSuffix": p.unrecognisedSuffixes,
                        "refrain": p.refrain ?? ""
                    ]
                }
            ]
        }

        // A. Kesit korpusu: bant × mod × ebeveyn ayarı × 100 seed.
        var corpus: [[String: Any]] = []
        let safeties: [(String, ContentSafety?)] = [("unfiltered", nil), ("mostProtective", .mostProtective)]
        for band in AgeBandResolver.bands {
            for mode in StoryMode.allCases {
                for (safetyName, safety) in safeties {
                    for i in 1...100 {
                        let intent = OfflineStoryIntent(childName: "Yeliz", seed: "audit-\(i)",
                            mode: mode, ageBand: band, safety: safety)
                        let start = Date()
                        var row: [String: Any] = ["band": band.description, "mode": mode.rawValue,
                                                  "safety": safetyName, "seed": "audit-\(i)"]
                        do {
                            let s = try composer.compose(catalog: catalog, intent: intent)
                            row.merge(record(s, millis: Date().timeIntervalSince(start) * 1000)) { a, _ in a }
                            row["ok"] = true
                        } catch {
                            row["ok"] = false
                            row["error"] = String(describing: error).prefix(400).description
                            row["millis"] = Date().timeIntervalSince(start) * 1000
                        }
                        corpus.append(row)
                    }
                }
            }
        }

        // B. Okuma dizisi: uygulamanın geçmiş/başlık/yeniden deneme davranışıyla
        // bir çocuğun art arda okuduğu masallar.
        var sequences: [[String: Any]] = []
        let patterns: [(String, [StoryMode])] = [
            ("rotating", [.bedtime, .learning, .adventure]),
            ("bedtimeOnly", [.bedtime]),
            ("learningOnly", [.learning]),
            ("adventureOnly", [.adventure])
        ]
        for band in AgeBandResolver.bands {
            for (patternName, modes) in patterns {
                for child in 0..<3 {
                    var history: [RecentContent] = []
                    var titles: [String] = []
                    for index in 0..<60 {
                        let mode = modes[index % modes.count]
                        var row: [String: Any] = ["band": band.description, "pattern": patternName,
                                                  "child": child, "index": index, "mode": mode.rawValue]
                        var story: ComposedStory?
                        var tries = 0
                        var lastError = ""
                        for attempt in 0..<3 {
                            tries += 1
                            let intent = OfflineStoryIntent(
                                childName: "Yeliz", seed: "audit-seq-\(band)-\(patternName)-c\(child)-s\(index)-a\(attempt)",
                                mode: mode, ageBand: band, recent: history, safety: .mostProtective,
                                recentTitles: Set(titles))
                            do {
                                let s = try composer.compose(catalog: catalog, intent: intent)
                                if s.isClean { story = s; break }
                                lastError = "unclean"
                            } catch {
                                lastError = String(describing: error).prefix(200).description
                            }
                        }
                        row["tries"] = tries
                        if let s = story {
                            row["ok"] = true
                            row["title"] = s.title
                            row["blueprint"] = s.blueprintID.rawValue
                            row["mechanism"] = mechanismOf[s.blueprintID] ?? "?"
                            row["setting"] = s.content.setting.id.rawValue
                            row["companion"] = s.content.companion.id.rawValue
                            row["discovery"] = s.content.discovery.id.rawValue
                            row["fingerprint"] = s.fingerprint
                            let used = s.pages.flatMap(\.variantIDs)
                            row["variants"] = used.map(\.rawValue)
                            row["text"] = s.pages.map(\.text)
                            history.insert(RecentContent(
                                blueprintID: s.blueprintID, settingID: s.content.setting.id,
                                companionID: s.content.companion.id, discoveryID: s.content.discovery.id,
                                variantIDs: Set(used)), at: 0)
                            history = Array(history.prefix(SelectionScoring.historyWindow))
                            titles.insert(s.title, at: 0)
                            titles = Array(titles.prefix(Self.titleMemory))
                        } else {
                            row["ok"] = false
                            row["error"] = lastError
                        }
                        sequences.append(row)
                    }
                }
            }
        }

        // C. Ad dayanıklılığı: aynı seed'ler, farklı adlar.
        var names: [[String: Any]] = []
        let band56 = AgeBand(lowerBound: 5, upperBound: 6)
        for name in Self.names {
            for mode in StoryMode.allCases {
                for i in 1...4 {
                    let intent = OfflineStoryIntent(childName: name, seed: "audit-name-\(i)",
                                                    mode: mode, ageBand: band56)
                    var row: [String: Any] = ["name": name, "mode": mode.rawValue, "seed": "audit-name-\(i)"]
                    do {
                        let s = try composer.compose(catalog: catalog, intent: intent)
                        row["ok"] = true
                        row["isClean"] = s.isClean
                        row["blueprint"] = s.blueprintID.rawValue
                        row["title"] = s.title
                        row["text"] = s.pages.map(\.text)
                        row["badSuffix"] = s.pages.flatMap(\.unrecognisedSuffixes)
                    } catch {
                        row["ok"] = false
                        row["error"] = String(describing: error).prefix(200).description
                    }
                    names.append(row)
                }
            }
        }

        // D. Kapsama matrisi (motorun kendi raporu).
        let coverage = CoverageReport(catalog: catalog).cells.map { cell -> [String: Any] in
            ["band": cell.band.description, "mode": cell.mode.rawValue, "safety": cell.safety.rawValue,
             "blueprints": cell.blueprints.map(\.rawValue), "mechanisms": cell.mechanisms.sorted(),
             "topics": cell.topics.map(\.rawValue), "continues": cell.continues]
        }

        // E. Katalog envanteri.
        let inventory: [String: Any] = [
            "version": catalog.version,
            "blueprints": catalog.blueprints.map { bp -> [String: Any] in
                ["id": bp.id.rawValue, "mechanism": bp.mechanismKey,
                 "editorialName": bp.editorialName ?? "", "hasRefrain": bp.refrain != nil]
            },
            "settings": catalog.settings.count,
            "companions": catalog.companions.count,
            "objects": catalog.objects.count
        ]

        let dump: [String: Any] = [
            "takenAt": ISO8601DateFormatter().string(from: Date()),
            "catalogLoadMillis": loadMillis,
            "historyWindow": SelectionScoring.historyWindow,
            "inventory": inventory,
            "coverage": coverage,
            "corpus": corpus,
            "sequences": sequences,
            "names": names
        ]
        let data = try JSONSerialization.data(withJSONObject: dump, options: [.sortedKeys])
        try data.write(to: URL(fileURLWithPath: out))
        print("denetim dökümü yazıldı: \(out) (\(data.count) bayt)")
    }
}
