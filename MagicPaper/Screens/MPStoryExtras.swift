import SwiftUI

// MARK: - Masalın tasarımda kullanılan türetilmiş alanları

extension Story {

    /// Kapak/tile rengini ve ikonunu veren temsili masal dünyası.
    ///
    /// Masal yazılırken KARARLAŞTIRILIR ve kaydedilir; burada yeniden
    /// hesaplanmaz. Sebebi tek satırda: kapak, masalın bir özelliğidir, o anki
    /// katalogun değil. Her çizimde katalogdan mekân aranıyor olsaydı, kapak
    /// katalog yüklenemediğinde sessizce değişir ve içerik büyüdükçe eski
    /// masalların kapakları altlarından kayardı.
    ///
    /// `worldID` yoksa eski tema haritasına düşer — motor öncesi masallar ve
    /// bu alan eklenmeden kaydedilmiş olanlar aynen çalışmaya devam eder.
    var mpWorld: MP.World {
        if let id = origin?.worldID, let world = MP.World(rawValue: id) { return world }
        return MP.World.from(theme: theme)
    }

    /// Boyalı dünya kapağı için masalın gerçekten bilinen dünyası. Temadan
    /// tahmin edilen dünya (`mpWorld`'ün geri düşüşü) kapağa konmaz: beş arkadaş
    /// masallarının hepsi dinozor vadisi kapağı alıyordu (10 Aralık simülatör turu).
    var mpPaintedWorld: MP.World? {
        guard let id = origin?.worldID else { return nil }
        if let world = MP.World(rawValue: id) { return world }
        // Beş arkadaş pilotunun tek dünyası Fısıldayan Orman.
        if id.hasPrefix("pilot56_world_whispering_forest") { return .orman }
        return nil
    }

    var mpAccent: Color { mpWorld.accent }
    var mpSymbol: String { mpWorld.symbol }

    /// En az bir sayfası çizilmişse masal "Görselli"dir.
    var isIllustrated: Bool {
        // Takılı kalmış eski masal metin masalı olarak açılır: sayfalarında
        // kalmış çizim izleri onu "Görselli" yapmaz.
        guard !opensAsTextOnly else { return false }
        return pages.contains { $0.imageUrl != nil || $0.imageFileName != nil }
    }

    /// Kapak olarak gösterilecek varlık adı.
    ///
    /// Yalnızca Günlük masalının boyalı kapağı. Metin masallarının görseli
    /// yok; her biri kendi kâğıt mozaik kapağını taşır (`mpMosaicCover`).
    /// Eskiden hepsine aynı "StoryCoverDefault" illüstrasyonu konuyordu; her
    /// masal aynı kitap gibi görünüyordu, kaldırıldı (Batuhan, 20 Ekim 2026).
    var mpDefaultCoverAsset: String? {
        ClassicsCatalog.coverAsset(for: id)
    }

    // MARK: - Cover System

    /// Explicit cover presentation decision.
    ///
    /// Asset existence does not implicitly define story type — this property
    /// makes the decision explicit. Text-only stories use the generative
    /// mosaic; illustrated stories use their own cover images.
    var mpCoverStyle: StoryCoverStyle {
        if isIllustrated || (!opensAsTextOnly && (coverImageFileName != nil || coverImageUrl != nil)) {
            return .illustrated
        }
        return .magicPaperMosaic
    }

    /// The generative mosaic cover configuration for this story.
    ///
    /// Computed via a stateless generator — no coupling from the model layer
    /// into the UI layer. Only meaningful when `mpCoverStyle == .magicPaperMosaic`.
    var mpMosaicCover: MagicPaperCoverConfiguration {
        MagicPaperCoverGenerator.configuration(
            for: id.uuidString,
            theme: CoverTheme.from(world: mpWorld)
        )
    }

    /// Okuma ilerlemesi 0…1. Kayıtlı son sayfadan hesaplanır.
    ///
    /// Tek sayfalık masal özel olarak ele alınır. Önceki biçim
    /// `guard pages.count > 1` diyordu, yani tek sayfalık bir masal okunmuş
    /// olsa bile sonsuza kadar `0` dönüyordu: kütüphanede hep "Oku" kalıyor,
    /// asla bitmiş sayılmıyordu. Bir sayfa okunduysa o masal bitmiştir.
    var mpProgress: Double {
        guard !pages.isEmpty, let last = lastReadPage else { return 0 }
        guard pages.count > 1 else { return last >= 0 ? 1 : 0 }
        return min(1, max(0, Double(last) / Double(pages.count - 1)))
    }

    /// Masal sonuna kadar okundu mu?
    ///
    /// Tek yerde söylenir çünkü üç çağrı yeri (kütüphane, ana sayfa, masal
    /// eylemleri sayfası) "bitti"yi aynı şekilde anlamak zorunda.
    var isFinished: Bool { mpProgress >= 1 }

    /// "8 sayfa · Dün" — sayılar her zaman birim sözcüğüyle.
    var mpMeta: String {
        MPText.storyMeta(pageCount: pages.count, date: createdAt)
    }

    /// Kütüphane satırı: "8 sayfa · Dün · Elif"
    var mpMetaWithChild: String {
        MPText.storyMeta(pageCount: pages.count, date: createdAt, childName: childName)
    }
}

// MARK: - Favoriler
//
// `Story` modelinde favori alanı yok; kalıcılık ayrı bir liste üzerinden
// yürütülür ki mevcut kayıtlı masalların kod çözümü bozulmasın. Kesişimden
// önce `UserDefaults["mp_favoriteStoryIDs"]`, sonra `Flags/favorites.json`
// (E1); hangisi olduğuna `LibraryShelf` karar verir.
//
// Masallar'daki masallar ve seriler çocuk başına, eklendikleri günle ayrı durur
// (`mp_listAdded`, 30 Aralık 2026): kardeşin kalbi öbürünün Listem'inde görünmesin.

@MainActor
final class MPFavorites: ObservableObject {
    static let shared = MPFavorites(library: LibraryPersistence.shelf)

    private let library: LibraryShelf
    @Published private(set) var ids: Set<String>

    struct Saved: Equatable {
        let id: UUID
        /// 30 Aralık 2026'dan önce eklenenlerde yok.
        let addedAt: Date?
    }

    static let addedKey = "mp_listAdded"
    private let defaults: UserDefaults
    private let childID: () -> UUID?
    private let isTale: (UUID) -> Bool
    private let now: () -> Date
    /// Çocuk → kitap → eklendiği an.
    @Published private(set) var added: [String: [String: Date]]

    init(library: LibraryShelf, defaults: UserDefaults = .standard, childID: (() -> UUID?)? = nil,
         isTale: ((UUID) -> Bool)? = nil, now: @escaping () -> Date = Date.init) {
        self.library = library
        self.defaults = defaults
        self.childID = childID ?? { ProfileManager.shared.currentProfile?.id }
        self.isTale = isTale ?? { ClassicsCatalog.contains($0) || ClassicsLibrary.shared.item($0) != nil }
        self.now = now
        ids = library.loadFavorites()
        added = Self.loadAdded(defaults)
    }

    private static func loadAdded(_ defaults: UserDefaults) -> [String: [String: Date]] {
        defaults.dictionary(forKey: addedKey) as? [String: [String: Date]] ?? [:]
    }

    private var child: String { childID()?.uuidString ?? "none" }

    func contains(_ id: UUID) -> Bool {
        ids.contains(id.uuidString) || added[child]?[id.uuidString] != nil
    }

    /// Açık çocuğun listesi; sırayı ekran kurar. Eski kayıtlar bütün çocuklarda görünür.
    var saved: [Saved] {
        let mine = added[child] ?? [:]
        return ids.union(mine.keys).sorted().compactMap { key in
            UUID(uuidString: key).map { Saved(id: $0, addedAt: mine[key]) }
        }
    }

    /// Döndürülen değer: yeni favori durumu.
    @discardableResult
    func toggle(_ id: UUID) -> Bool {
        // Açılışta okunamayan liste (kilitli cihaz) şimdi okunuyorsa önce o alınır.
        if let recovered = library.favoritesIfRecovered() { ids = recovered }
        let key = id.uuidString, saves = !contains(id)
        var next = ids
        if !saves { next.remove(key) } else if !isTale(id) { next.insert(key) }
        if next != ids {
            ids = next
            library.saveFavorites(ids)
        }
        added[child, default: [:]][key] = saves ? now() : nil
        defaults.set(added, forKey: Self.addedKey)
        return saves
    }

    /// Silinen çocuğun listesi.
    func forget(child id: UUID) {
        guard added.removeValue(forKey: id.uuidString) != nil else { return }
        defaults.set(added, forKey: Self.addedKey)
    }

    /// Aile verisi silinince bellekteki liste de gider.
    func reload() {
        ids = library.loadFavorites()
        added = Self.loadAdded(defaults)
    }
}

// MARK: - Profil

extension UserProfile {
    var mpAgeRange: MPAgeRange { MPAgeRange.from(age: age) }

    /// Avatar rengi addan türetilir; profil ekranında elle de seçilebilir.
    var mpColor: Color { MP.C.avatarAccents[mpColorIndex] }

    /// `MP.C.avatarAccents` içindeki sıra: seçilmişse o, yoksa addan türeyen.
    var mpColorIndex: Int {
        let count = MP.C.avatarAccents.count
        let stored = UserDefaults.standard.integer(forKey: "mp_avatarColor_\(id.uuidString)")
        if stored > 0, stored - 1 < count { return stored - 1 }
        let sum = name.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return sum % count
    }

    /// Düzenlemeden sonraki yaş. Bant aynıysa yaş değişmez: yalnızca adı
    /// düzeltmek çocuğun yaşını bandın temsilî yaşına çekmemeli.
    func ageAfterEdit(to range: MPAgeRange) -> Int {
        mpAgeRange == range ? age : range.representativeAge
    }

    static func storeColorIndex(_ index: Int, for id: UUID) {
        UserDefaults.standard.set(index + 1, forKey: "mp_avatarColor_\(id.uuidString)")
    }
}

// MARK: - Günlük masal kategorisi
//
// Kategorinin kendi `emoji` ve sistem renkleri (indigo/teal…) tasarım sistemine
// aykırı olduğu için arayüzde bu eşleme kullanılır: Lucide→SF Symbol ikonu ve
// muted tema aksanı.

extension DailyStoryCategory {
    var mpSymbol: String {
        switch self {
        case .bedtime:     return "moon"
        case .morning:     return "sun.max"
        case .educational: return "book"
        case .values:      return "heart"
        case .adventure:   return "tent"
        case .nature:      return "tree"
        }
    }

    var mpAccent: Color {
        switch self {
        case .bedtime:     return MP.World.uzay.accent
        case .morning:     return MP.C.reward
        case .educational: return MP.World.deniz.accent
        case .values:      return MP.World.krallik.accent
        case .adventure:   return MP.World.korsan.accent
        case .nature:      return MP.World.orman.accent
        }
    }
}
