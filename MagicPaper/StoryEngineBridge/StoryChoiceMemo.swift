import Foundation
import StoryEngine

/// Masal yazma adımlarının katalogdan sorduğu cevaplar, bir kez hesaplanıp saklanır.
///
/// "Bu türün konuları" ve "bu konuyu kim yazabilir" soruları bütün kataloğu
/// tarar. Ekran bunları her çizimde ana iş parçacığında soruyordu: tek bir tür
/// seçimi gerçek katalogla 300 ms'lik işi birkaç kez yapıyor, tepe tam dönerken
/// ekran donuyordu (23 Aralık 2026, ölçüldü). Cevap yalnızca kataloğa, yaş
/// bandına ve güvenlik ayarına bağlıdır; `warm` hepsini arka planda hazırlar.
///
/// Kilit yalnızca sözlüğü korur, hesap kilidin dışındadır: ana iş parçacığı
/// arka planın bitmesini beklemez, eksik olan tek cevabı kendisi hesaplar.
final class StoryChoiceMemo: @unchecked Sendable {

    /// Cevapların bağlı olduğu her şey, katalog dışında. Katalog değişince
    /// (`resetSourceCache`) bellek de yenisiyle değişir.
    struct Child: Hashable, Sendable {
        let band: AgeBand?
        let safety: ContentSafety?
    }

    private enum Question: Hashable {
        case modes
        case topics(StoryMode)
        case occasions(StoryMode)
        case relations(StoryMode?)
        case companions(StoryMode?, topicID: String?)
    }

    private struct Key: Hashable {
        let child: Child
        let question: Question
    }

    private let selector = BlueprintSelector()
    private let lock = NSLock()
    private var answers: [Key: Any] = [:]
    private var warmed: Set<Child> = []
    /// Kataloğun kaç kez tarandığı: testler tekrar taranmadığını buradan görür.
    private var scans = 0

    var scanCount: Int {
        lock.lock(); defer { lock.unlock() }
        return scans
    }

    func modes(for child: Child, in catalog: ContentCatalog) -> [StoryMode] {
        remember(.modes, child) {
            selector.availableModes(catalog: catalog, ageBand: child.band, safety: child.safety)
        }
    }

    func topics(for child: Child, mode: StoryMode, in catalog: ContentCatalog) -> [CatalogStoryTopic] {
        remember(.topics(mode), child) {
            selector.availableTopics(catalog: catalog, intent: OfflineStoryIntent(
                childName: "", seed: "topics", mode: mode, ageBand: child.band, safety: child.safety))
        }
    }

    func occasions(for child: Child, mode: StoryMode, in catalog: ContentCatalog) -> [String] {
        remember(.occasions(mode), child) {
            selector.availableOccasions(catalog: catalog, intent: OfflineStoryIntent(
                childName: "", seed: "occasions", mode: mode, ageBand: child.band, safety: child.safety))
                .map(\.id.rawValue)
        }
    }

    func relations(for child: Child, mode: StoryMode?, in catalog: ContentCatalog) -> [FamilyRelationKind] {
        remember(.relations(mode), child) {
            selector.availableFamilyRelations(catalog: catalog, mode: mode, ageBand: child.band, safety: child.safety)
        }
    }

    /// Fikir kartı ve Masal ailem kişisi olmayan istek; onlar her seferinde sorulur.
    func companions(for child: Child, mode: StoryMode?, topicID: String?,
                    in catalog: ContentCatalog) -> [CatalogCompanion] {
        remember(.companions(mode, topicID: topicID), child) {
            selector.companionCandidates(catalog: catalog, intent: OfflineStoryIntent(
                childName: "", seed: "candidates", mode: mode, ageBand: child.band,
                subOption: topicID, safety: child.safety), idea: nil)
        }
    }

    /// Bir çocuğun adımlarda karşılaşacağı her soruyu cevaplar. Ana iş
    /// parçacığının dışında çağrılır; aynı çocuk için ikinci çağrı bir şey yapmaz.
    func warm(_ child: Child, in catalog: ContentCatalog) {
        lock.lock()
        let isNew = warmed.insert(child).inserted
        lock.unlock()
        guard isNew else { return }
        _ = relations(for: child, mode: nil, in: catalog)
        for mode in modes(for: child, in: catalog) {
            _ = relations(for: child, mode: mode, in: catalog)
            _ = occasions(for: child, mode: mode, in: catalog)
            for topic in topics(for: child, mode: mode, in: catalog) {
                _ = companions(for: child, mode: mode, topicID: topic.id.rawValue, in: catalog)
            }
            _ = companions(for: child, mode: mode, topicID: nil, in: catalog)
        }
    }

    private func remember<Answer>(_ question: Question, _ child: Child, _ scan: () -> Answer) -> Answer {
        let key = Key(child: child, question: question)
        lock.lock()
        if let known = answers[key] as? Answer { lock.unlock(); return known }
        lock.unlock()
        let answer = scan()
        lock.lock()
        answers[key] = answer
        scans += 1
        lock.unlock()
        return answer
    }
}
