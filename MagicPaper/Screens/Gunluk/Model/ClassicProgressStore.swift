import Foundation
import Combine

/// Günlük masallarında çocuğun kaldığı yer (FAZ 20).
///
/// Motor masalları `StoryGenerationManager`'da duruyor; Günlük masalları
/// orada durmaz, çünkü çocuğun Kitaplık'ına ait değiller. Bu defter yalnızca
/// "nerede kaldı, ne zaman açtı, bitirdi mi, hangi anlatımı seçti" sorularını
/// tutar. Çocuk başına ayrı, cihazda kalır.
@MainActor
final class ClassicProgressStore: ObservableObject {

    static let shared = ClassicProgressStore()

    struct Entry: Codable, Equatable {
        /// Ulaşılan en ileri sayfa (0'dan).
        var page: Int
        var resumePage: Int?
        var pageCount: Int
        var openedAt: Date
        var finishedAt: Date?
        var narration: ClassicNarration

        var isFinished: Bool { finishedAt != nil }
        var wasOpened: Bool { pageCount > 0 }
        /// 0…1, "Kaldığın yerden" çubuğu için.
        var fraction: Double { pageCount > 0 ? min(Double(page + 1) / Double(pageCount), 1) : 0 }
    }

    @Published private(set) var entries: [UUID: Entry] = [:]

    private let defaults: UserDefaults
    private let childID: () -> UUID?
    private let now: () -> Date
    private var loadedFor: UUID??

    init(
        defaults: UserDefaults = .standard,
        childID: (() -> UUID?)? = nil,
        now: @escaping () -> Date = Date.init
    ) {
        self.defaults = defaults
        self.childID = childID ?? { ProfileManager.shared.currentProfile?.id }
        self.now = now
        reload()
    }

    var activeChildID: UUID? { childID() }

    private var key: String { "mp_classicProgress." + (activeChildID?.uuidString ?? "none") }

    /// Çocuk değiştiyse onun defterini oku.
    func reload() {
        let current = childID()
        guard loadedFor != .some(current) else { return }
        loadedFor = .some(current)
        if let data = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode([UUID: Entry].self, from: data) {
            entries = decoded
        } else {
            entries = [:]
        }
    }

    func invalidateCache() {
        loadedFor = nil
        entries = [:]
    }

    func entry(_ id: UUID) -> Entry? {
        reload()
        return entries[id]
    }

    /// Okuyucu açılırken. Sayfa sayısı anlatıma göre değişir, burada yazılır.
    func markOpened(_ id: UUID, pageCount: Int, narration: ClassicNarration) {
        reload()
        var entry = entries[id] ?? Entry(page: 0, pageCount: pageCount, openedAt: now(),
                                         finishedAt: nil, narration: narration)
        if entry.narration != narration || entry.pageCount != pageCount {
            // Başka anlatım başka sayfalar demek: yer baştan.
            entry.page = 0
            entry.resumePage = nil
            entry.pageCount = pageCount
            entry.narration = narration
        }
        entry.openedAt = now()
        entries[id] = entry
        save()
    }

    /// Okuyucunun her kalıcı sayfa değişiminde.
    func saveProgress(_ id: UUID, page: Int) {
        saveReadingPosition(id, for: activeChildID, resumePage: nil, furthestPage: page)
    }

    func saveReadingPosition(_ id: UUID, for childID: UUID?, resumePage: Int?, furthestPage: Int?) {
        let isActive = childID == activeChildID
        if isActive { reload() }
        let storageKey = "mp_classicProgress." + (childID?.uuidString ?? "none")
        var ledger = isActive ? entries : defaults.data(forKey: storageKey).flatMap {
            try? JSONDecoder().decode([UUID: Entry].self, from: $0)
        } ?? [:]
        guard var entry = ledger[id] else { return }
        let lastPage = max(entry.pageCount - 1, 0)
        if let furthestPage {
            entry.page = max(entry.page, min(furthestPage, lastPage))
            if entry.pageCount > 0, entry.page >= lastPage, entry.finishedAt == nil {
                entry.finishedAt = now()
            }
        }
        if let resumePage { entry.resumePage = min(max(0, resumePage), lastPage) }
        entry.openedAt = now()
        ledger[id] = entry
        if isActive {
            entries = ledger
            save()
        } else if let data = try? JSONEncoder().encode(ledger) {
            defaults.set(data, forKey: storageKey)
        }
    }

    /// Detaydaki "ANLATIM" seçimi; okuyucu bu anlatımla açılır.
    func narration(for id: UUID) -> ClassicNarration {
        entry(id)?.narration ?? .soft
    }

    func setNarration(_ narration: ClassicNarration, for id: UUID) {
        reload()
        guard var entry = entries[id] else {
            entries[id] = Entry(page: 0, pageCount: 0, openedAt: .distantPast, finishedAt: nil, narration: narration)
            save()
            return
        }
        guard entry.narration != narration else { return }
        entry.narration = narration
        entry.page = 0
        entry.resumePage = nil
        entries[id] = entry
        save()
    }

    /// Bitirilmiş masallar (günün masalı seçimi okunmamışı öne alır).
    var finishedIDs: Set<UUID> {
        reload()
        return Set(entries.filter { $0.value.isFinished }.map(\.key))
    }

    /// "Kaldığın yerden": açılmış ve bitmemiş;
    /// en son açılan önce.
    func inProgress(limit: Int = 6) -> [(id: UUID, entry: Entry)] {
        reload()
        return entries
            .filter { !$0.value.isFinished && $0.value.wasOpened }
            .sorted { lhs, rhs in
                if lhs.value.openedAt != rhs.value.openedAt { return lhs.value.openedAt > rhs.value.openedAt }
                return lhs.key.uuidString < rhs.key.uuidString
            }
            .prefix(limit)
            .map { (id: $0.key, entry: $0.value) }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        defaults.set(data, forKey: key)
    }
}
