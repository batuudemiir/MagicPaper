import Foundation
import StoryEngine
import SwiftUI

struct Story: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    /// The child's name, for display and for personalising the text.
    ///
    /// **Not identity.** Use `childProfileID` to decide whose story this is:
    /// a name changes, and two children can share one.
    var childName: String
    /// Which profile this story belongs to.
    ///
    /// Optional because stories written before this field existed decode with
    /// `nil`, and are matched by name instead (see `belongs(to:)`). New stories
    /// always carry it.
    var childProfileID: UUID?
    var theme: StoryTheme
    var language: StoryLanguage
    var status: StoryStatus
    var pages: [StoryPage]
    /// Masalın sonunda gösterilen, dünya hakkında gerçek bir bilgi (30 Ekim 2026).
    ///
    /// Masalın **metninde geçmiyor**, kapanış yaprağında duruyor. Gerçek bir
    /// çocuk kitabı "Güneş de bir yıldızdır" cümlesini anlatının içine koymaz;
    /// koyarsa kahramanı olan bir ders sayfası olur. Bilgi arkaya, kaynağıyla.
    ///
    /// Optional, çünkü her masalın bilgisi yok ve bu alandan önce yazılmış
    /// masalların hiç yok (eksik anahtar `nil` olarak decode ediliyor).
    var fact: StoryFact?
    var coverImageFileName: String? // Changed from Data to filename
    var coverImageUrl: String?
    var createdAt: Date
    var lastReadPage: Int?
    /// Last text page seen on this device, independent of furthest progress.
    var resumePage: Int?
    var awaitsFirstOpening: Bool?

    static func awaitingFirstOpening(in stories: [Story], for childID: UUID) -> Story? {
        stories.first { $0.childProfileID == childID && $0.awaitsFirstOpening == true && $0.lastReadAt == nil }
    }
    /// Bu masal en son ne zaman okundu.
    ///
    /// `lastReadPage` "nerede kalındı"yı söylüyordu, "ne zaman"ı hiçbir şey
    /// söylemiyordu — ve ana sayfadaki "kaldığın yer" kartı tam olarak bu
    /// soruyu sormak zorunda. Bu alan olmadan en iyi tahmin masalın
    /// **oluşturulma** sırasıydı: dün yaratılıp bir sayfa okunup bırakılan
    /// masal, bu akşam okunan iki haftalık masalın önüne geçiyordu.
    ///
    /// Bu alandan önce okunmuş masallarda `nil` — bir defalık bir boşluk,
    /// çocuk o masalı bir kez daha açtığında kapanır.
    var lastReadAt: Date?
    var currentProgress: String?
    /// Where an engine-built story came from.
    ///
    /// Nil for stories the old pipeline made. Carrying it is what makes
    /// "the same story again" mean something: every input that determined the
    /// text is here, so a regeneration can be checked rather than hoped for.
    /// It is also the only thing that can answer which ideas and companions
    /// people actually choose, and it answers with ids rather than with
    /// Turkish display strings.
    var origin: StoryOrigin?
    /// Görselli kitabın anlık görüntüsü (B2): kaydedildiği andaki avatar ve
    /// kütüphane sürümleri. `nil` = metin kitabı, bugünkü her masal gibi.
    /// Çözücüsü atmaz; bkz. `StoryIllustration`.
    var illustration: StoryIllustration?

    // Equatable conformance
    static func == (lhs: Story, rhs: Story) -> Bool {
        lhs.id == rhs.id
    }
    
    init(id: UUID = UUID(), title: String, childName: String, childProfileID: UUID? = nil, theme: StoryTheme, language: StoryLanguage, status: StoryStatus = .uploading, pages: [StoryPage] = [], coverImageFileName: String? = nil, coverImageUrl: String? = nil, origin: StoryOrigin? = nil) {
        self.id = id
        self.title = title
        self.childName = childName
        self.childProfileID = childProfileID
        self.theme = theme
        self.language = language
        self.status = status
        self.pages = pages
        self.coverImageFileName = coverImageFileName
        self.coverImageUrl = coverImageUrl
        self.createdAt = Date()
        self.lastReadPage = nil
        self.lastReadAt = nil
        self.currentProgress = nil
        self.origin = origin
    }
}

/// Everything that decided a story's text, kept with the story.
struct StoryOrigin: Codable, Equatable {
    /// The seed the story was built from. Same seed and same inputs, same book.
    var seed: String
    /// The card the child chose. Nil means they chose "surprise me".
    var storyIdeaID: String?
    var blueprintID: String
    var settingID: String
    var companionID: String
    var discoveryID: String
    /// Stable over the inputs that determine the text, so two builds can be
    /// compared without diffing prose.
    var fingerprint: String
    /// Which catalog produced it. Content grows; without this, "the same seed"
    /// stops meaning the same story and nobody can tell why.
    var catalogVersion: String
    /// Exact source for future continuation; never backfilled by catalog version alone.
    var contentSource: ContentSourceMetadata? = nil
    /// The cover this story was given, decided once from where it is set.
    ///
    /// Stored rather than derived on demand: a cover is a property of the book,
    /// not of whatever the catalog happens to hold when a list is drawn. Nil for
    /// stories written before covers were tied to the setting.
    var worldID: String?
    /// The parent's intent the story was built for (`StoryMode.rawValue`).
    ///
    /// Always one of the three modes, never "surprise": a surprise is resolved
    /// to a mode before composing, and `selectionStrategy` records that it
    /// was one. Nil for stories written before modes existed.
    ///
    /// Read it through `mode`, never `StoryMode(rawValue:)`: stories written
    /// before 3 October 2026 store `"growth"` for what is now `learning`, and
    /// the stored value is not rewritten.
    var modeID: String?
    /// `StorySelectionStrategy.rawValue`: whether the parent picked the mode
    /// or asked MagicPaper to. Nil for stories written before modes existed.
    ///
    /// Faz 13: a series is only ever continued from a story whose strategy is
    /// `"direct"`. A surprise is a one-off.
    var selectionStrategy: String?
    /// The age band the story was written for (`"5-6"`). Nil for older stories.
    var ageBand: String?
    /// A choice within the mode. The place exists before the product decision
    /// does, so the stored model does not change when it arrives; today it is
    /// always nil. Nil for every story written before it existed.
    var subOptionID: String?
    /// The Masal ailem character the story was written with (FAZ 11), as its
    /// id. Never the name: the name is already in the text, written the way it
    /// was spelled that day. Nil for stories without one and for every story
    /// written before FAZ 11.
    var familyCharacterID: String? = nil
    /// That character's relation (`FamilyRelationKind.rawValue`, e.g.
    /// "animal"), kept so the story still says what kind of character it had
    /// after the character itself is deleted. Nil whenever the id is.
    var familyRelation: String? = nil
    /// The series this story is an episode of (FAZ 13), as `StorySeries.id`.
    /// Nil for every standalone story, for the first story of a series (which
    /// was written before the series existed), and for every story written
    /// before FAZ 13.
    var seriesID: String? = nil
    /// Which episode (2…5). Nil whenever `seriesID` is.
    var seriesEpisode: Int? = nil
    /// Bu masalın kullandığı proza satırlarının kimlikleri (D2, 22 Ekim 2026).
    ///
    /// Sonraki masalın aynı cümleleri seçmemesi için saklanıyor: motorda
    /// soğuma mekân, arkadaş ve nesne eksenlerinde çalışıyordu ama cümlenin
    /// kendisinde hiçbir hafıza yoktu, ve ölçülen tekrar oranı bunun bedelini
    /// gösteriyordu.
    ///
    /// Kimlik, metin değil: metin zaten sayfalarda duruyor ve o masalın
    /// kaydıdır. Kimlik ise havuzdaki satırı işaret eder, yani soğutulacak
    /// şeyi. Nil, bu alandan önce yazılmış her masal — ve o masallar seçimi
    /// hiç etkilemez.
    var variantIDs: [String]? = nil
    /// İlk sayfaya bir hatırlama cümlesi eklendi mi (Faz 10, `StoryMemory`).
    /// Nil, bu alandan önce yazılmış her masal.
    var recalled: Bool? = nil
    /// Hangi özel gün için yazıldı (E6, `SpecialDayKind.occasionID`). Nil, her
    /// sıradan masal ve bu alandan önce yazılmış her masal. Özel gün masalı
    /// devam ettirilmez.
    var occasionID: String? = nil
    /// Beş arkadaş pilotu: masalın yazıldığı P56 kitabının kimliği (26 Kasım
    /// 2026). Bir sonraki masalda motor bu çocuğun okuduğu kitapları atlasın
    /// diye saklanıyor (`P56RecentBooks`). Kimlik, metin değil. Nil, eski
    /// motorun her masalı ve bu alandan önce yazılmış her P56 masalı.
    var p56BookID: String? = nil

    /// The mode this story was written in, old names included.
    var mode: StoryMode? { modeID.flatMap(StoryMode.init(storedID:)) }
}

extension StoryOrigin {
    private enum CodingKeys: String, CodingKey {
        case seed, storyIdeaID, blueprintID, settingID, companionID, discoveryID, fingerprint, catalogVersion
        case contentSource, worldID, modeID, selectionStrategy, ageBand, subOptionID
        case familyCharacterID, familyRelation, seriesID, seriesEpisode, variantIDs, recalled, occasionID
        case p56BookID
    }

    init(from decoder: Decoder) throws {
        let value = try decoder.container(keyedBy: CodingKeys.self)
        seed = try value.decode(String.self, forKey: .seed)
        storyIdeaID = try value.decodeIfPresent(String.self, forKey: .storyIdeaID)
        blueprintID = try value.decode(String.self, forKey: .blueprintID)
        settingID = try value.decode(String.self, forKey: .settingID)
        companionID = try value.decode(String.self, forKey: .companionID)
        discoveryID = try value.decode(String.self, forKey: .discoveryID)
        fingerprint = try value.decode(String.self, forKey: .fingerprint)
        catalogVersion = try value.decode(String.self, forKey: .catalogVersion)
        contentSource = value.contains(.contentSource)
            ? try value.decode(ContentSourceMetadata.self, forKey: .contentSource) : nil
        worldID = try value.decodeIfPresent(String.self, forKey: .worldID)
        modeID = try value.decodeIfPresent(String.self, forKey: .modeID)
        selectionStrategy = try value.decodeIfPresent(String.self, forKey: .selectionStrategy)
        ageBand = try value.decodeIfPresent(String.self, forKey: .ageBand)
        subOptionID = try value.decodeIfPresent(String.self, forKey: .subOptionID)
        familyCharacterID = try value.decodeIfPresent(String.self, forKey: .familyCharacterID)
        familyRelation = try value.decodeIfPresent(String.self, forKey: .familyRelation)
        seriesID = try value.decodeIfPresent(String.self, forKey: .seriesID)
        seriesEpisode = try value.decodeIfPresent(Int.self, forKey: .seriesEpisode)
        variantIDs = try value.decodeIfPresent([String].self, forKey: .variantIDs)
        recalled = try value.decodeIfPresent(Bool.self, forKey: .recalled)
        occasionID = try value.decodeIfPresent(String.self, forKey: .occasionID)
        p56BookID = try value.decodeIfPresent(String.self, forKey: .p56BookID)
    }
}

extension Story {
    /// Whether this story belongs to a profile.
    ///
    /// Stated once because it was previously written out at six call sites, in
    /// two different ways: four compared names, and two also admitted any story
    /// whose name was empty — which quietly showed one child's story in every
    /// other child's library.
    ///
    /// Prefers the id. Falls back to the name only for stories saved before the
    /// id existed, and never treats an empty name as a match.
    func belongs(to profile: UserProfile) -> Bool {
        if let childProfileID { return childProfileID == profile.id }
        return !childName.isEmpty && childName == profile.name
    }

    /// The same test against an optional profile, for the many call sites that
    /// read `currentProfile`.
    func belongs(to profile: UserProfile?) -> Bool {
        guard let profile else { return false }
        return belongs(to: profile)
    }

    /// Whether deleting `profile` should delete this story too.
    ///
    /// Stricter than `belongs(to:)`, because this answer destroys data. A story
    /// saved before `childProfileID` existed is matched by name, and a name is
    /// not unique: if any other profile shares it, the story could be that
    /// child's, so it is kept. Showing a story on the wrong shelf is a display
    /// bug; deleting it from the wrong child is unrecoverable.
    func isSolelyOwned(by profile: UserProfile, among profiles: [UserProfile]) -> Bool {
        guard belongs(to: profile) else { return false }
        if childProfileID != nil { return true }
        return !profiles.contains { $0.id != profile.id && $0.name == childName }
    }
}

enum StoryStatus: String, Codable {
    case uploading = "uploading"
    case writingStory = "writingStory"
    case generatingImages = "generatingImages"
    case completed = "completed"
    case failed = "failed"
    
    var displayName: String {
        switch self {
        case .uploading: return "Fotoğraf yükleniyor..."
        case .writingStory: return "Hikaye yazılıyor..."
        case .generatingImages: return "İllüstrasyonlar oluşturuluyor..."
        case .completed: return "Tamamlandı"
        case .failed: return "Hata oluştu"
        }
    }
    
    var icon: String {
        switch self {
        case .uploading: return "arrow.up.circle"
        case .writingStory: return "pencil.circle"
        case .generatingImages: return "paintbrush.fill"
        case .completed: return "checkmark.circle.fill"
        case .failed: return "xmark.circle.fill"
        }
    }
}

/// Tam sayfa resmin üstündeki yazının rengi ve yeri. Resim yazıya boş yer
/// bırakarak çizilir; o yer burada söylenir.
struct StoryPagePicture: Codable, Equatable {
    enum Ink: String, Codable { case light, dark }
    enum Side: String, Codable { case top, bottom }

    let ink: Ink
    let text: Side
    /// Yazıya ayrılan boş yerin resimle buluştuğu yükseklik, resmin oranında: 0 üst, 1 alt.
    var textEdge: Double? = nil
    /// Telefonda yanlar kesilince görünür kalan yer: 0 sol, 1 sağ. Boşsa ortası.
    var focusX: Double? = nil
}

/// İsteğe bağlı, kitapla saklanan resim yönergesi. Rol ham metin tutulur:
/// gelecekte eklenen bir rol eski uygulamada bütün kitaplığı bozamaz.
struct StoryPageArt: Codable, Equatable {
    let role: String
    let altText: String?
    let sourceID: String?
    /// Tam sayfa resim: yazı resmin üstündedir (27 Aralık 2026).
    let picture: StoryPagePicture?

    let hasBundledMetadata: Bool
    let schemaVersion: Int?
    let assetRevision: Int?
    let assetDigest: String?
    let styleRevision: String?
    let bundledFileName: String?
    let subjectID: String?
    let subjectState: [String]?
    let variantIDs: [String]?
    let authoredSourceFingerprint: String?
    let bindingPolicyVersion: Int?
    let catalogVersion: String?

    init(role: String, altText: String?, sourceID: String?,
         picture: StoryPagePicture? = nil,
         schemaVersion: Int? = nil,
         assetRevision: Int? = nil,
         assetDigest: String? = nil,
         styleRevision: String? = nil,
         bundledFileName: String? = nil,
         subjectID: String? = nil,
         subjectState: [String]? = nil,
         variantIDs: [String]? = nil,
         authoredSourceFingerprint: String? = nil,
         bindingPolicyVersion: Int? = nil,
         catalogVersion: String? = nil) {
        self.role = role
        self.altText = altText
        self.sourceID = sourceID
        self.picture = picture
        self.schemaVersion = schemaVersion
        self.assetRevision = assetRevision
        self.assetDigest = assetDigest
        self.styleRevision = styleRevision
        self.bundledFileName = bundledFileName
        self.subjectID = subjectID
        self.subjectState = subjectState
        self.variantIDs = variantIDs
        self.authoredSourceFingerprint = authoredSourceFingerprint
        self.bindingPolicyVersion = bindingPolicyVersion
        self.catalogVersion = catalogVersion
        hasBundledMetadata = schemaVersion != nil || assetRevision != nil || assetDigest != nil
            || styleRevision != nil || bundledFileName != nil || subjectID != nil || subjectState != nil
            || variantIDs != nil || authoredSourceFingerprint != nil || bindingPolicyVersion != nil || catalogVersion != nil
    }

    private enum CodingKeys: String, CodingKey {
        case hasBundledMetadata
        case role, altText, sourceID, picture, schemaVersion, assetRevision, assetDigest, styleRevision, bundledFileName, subjectID, subjectState, variantIDs, authoredSourceFingerprint, bindingPolicyVersion, catalogVersion
    }

    init(from decoder: Decoder) throws {
        let values = try? decoder.container(keyedBy: CodingKeys.self)
        role = (try? values?.decode(String.self, forKey: .role)) ?? ""
        altText = try? values?.decode(String.self, forKey: .altText)
        sourceID = try? values?.decode(String.self, forKey: .sourceID)
        picture = try? values?.decode(StoryPagePicture.self, forKey: .picture)
        let bundleKeys: [CodingKeys] = [.schemaVersion, .assetRevision, .assetDigest, .styleRevision,
            .bundledFileName, .subjectID, .subjectState, .variantIDs, .authoredSourceFingerprint,
            .bindingPolicyVersion, .catalogVersion]
        hasBundledMetadata = bundleKeys.contains { values?.contains($0) == true }
            || ((try? values?.decode(Bool.self, forKey: .hasBundledMetadata)) == true)
        schemaVersion = try? values?.decode(Int.self, forKey: .schemaVersion)
        assetRevision = try? values?.decode(Int.self, forKey: .assetRevision)
        assetDigest = try? values?.decode(String.self, forKey: .assetDigest)
        styleRevision = try? values?.decode(String.self, forKey: .styleRevision)
        bundledFileName = try? values?.decode(String.self, forKey: .bundledFileName)
        subjectID = try? values?.decode(String.self, forKey: .subjectID)
        subjectState = try? values?.decode([String].self, forKey: .subjectState)
        variantIDs = try? values?.decode([String].self, forKey: .variantIDs)
        authoredSourceFingerprint = try? values?.decode(String.self, forKey: .authoredSourceFingerprint)
        bindingPolicyVersion = try? values?.decode(Int.self, forKey: .bindingPolicyVersion)
        catalogVersion = try? values?.decode(String.self, forKey: .catalogVersion)
    }

    var isBundledSpot: Bool {
        guard isSpot, schemaVersion == 1, let bindingPolicyVersion, [1, 2, 3, 4].contains(bindingPolicyVersion),
              let assetRevision, assetRevision > 0,
              let subjectState, !subjectState.isEmpty, subjectState.allSatisfy({ !$0.isEmpty }),
              let variantIDs, !variantIDs.isEmpty, variantIDs.allSatisfy({ !$0.isEmpty }) else { return false }
        if bindingPolicyVersion == 4 && !hasValidV4Metadata { return false }
        return [sourceID, assetDigest, styleRevision, bundledFileName, subjectID,
                authoredSourceFingerprint, catalogVersion].allSatisfy {
            guard let value = $0 else { return false }
            return !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    /// P56 policy-v4 pins retain the same asset namespace across the V4 and V5
    /// source releases; merely changing an old policy number
    /// cannot make an unrelated saved image valid. No current policy is loaded here.
    private var hasValidV4Metadata: Bool {
        guard ["five-friends-56-runtime-v4", "five-friends-56-runtime-v5"].contains(catalogVersion ?? ""),
              styleRevision == "magicpaper-gouache-v4-1",
              sourceID?.hasPrefix("v4_") == true,
              let file = bundledFileName, file.hasPrefix("v4_"), file.hasSuffix(".mpart"),
              StorySpotAssetResolver.isSafeFileName(file),
              let digest = assetDigest, let proof = authoredSourceFingerprint,
              P56StoryArtPolicy.isDigest(digest), P56StoryArtPolicy.isDigest(proof),
              variantIDs?.count == 1,
              variantIDs?.allSatisfy({ $0.hasPrefix("p56_runtime_p56_v4_") }) == true else { return false }
        return true
    }

    var description: String? {
        guard let text = altText?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        return text
    }

    var isSpot: Bool { role == "spot" && description != nil }
}

struct StoryPage: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var text: String
    var imagePrompt: String
    var imageFileName: String? // Changed from Data to filename
    var imageUrl: String?
    /// Sayfanın hazır sahnesi (B2). `nil` = metin sayfası.
    var scene: ScenePlate?
    /// Eski kayıtlarda yoktur; yokken mevcut üst-sahne düzeni korunur.
    var art: StoryPageArt?
    /// Optional authored semantics; absent on existing saved books.
    var reading: StoryPageReading?
    /// Sayfanın kaynak izi (20 Kasım 2026): metni oluşturan parçalar, sırayla.
    /// Eski kitaplarda yok ve sonradan üretilmez.
    var provenance: StoryPageProvenance?
    /// Sayfadaki yeni kelimeler (FAZ 17). FAZ 17 öncesi masallarda `nil`:
    /// masal metni yazıldıktan sonra değişmez, eski sayfalar kelimesiz kalır.
    var words: [StoryWord]?

    // Equatable conformance
    static func == (lhs: StoryPage, rhs: StoryPage) -> Bool {
        lhs.id == rhs.id
    }
    
    init(id: UUID = UUID(), title: String, text: String, imagePrompt: String, imageFileName: String? = nil, imageUrl: String? = nil) {
        self.id = id
        self.title = title
        self.text = text
        self.imagePrompt = imagePrompt
        self.imageFileName = imageFileName
        self.imageUrl = imageUrl
    }
}

/// Bir sayfada öğretilen kelime (FAZ 17, motorun `PageWord`'ü).
///
/// `surface`, kelimenin sayfa metnindeki asıl yazılışı ("müjdeliyordu"):
/// okuyucu paragrafları yeniden dizdiği için karakter ofseti değil, yazılış
/// taşınır ve paragrafta aranır.
/// Masalın sonunda gösterilen küratörlü bilgi; motorun `CatalogFact`'inin
/// ekranın ihtiyacı kadarı.
///
/// Kaynak alanları optional, çünkü iki tür bilgi var (karar: 30 Ekim 2026):
/// dışarıdan doğrulanmış bir iddianın kaynağı vardır ve gösterilir, gündelik
/// bir gözlemin yoktur. İkisi de onaydan geçmiş olmadan buraya gelmiyor.
struct StoryFact: Codable, Equatable, Hashable {
    let statement: String
    let sourceName: String?
    let sourceURL: String?
}

struct StoryWord: Codable, Equatable, Hashable {
    let id: String
    let term: String
    let meaning: String
    let surface: String

    init(id: String, term: String, meaning: String, surface: String) {
        self.id = id
        self.term = term
        self.meaning = meaning
        self.surface = surface
    }

    private enum CodingKeys: String, CodingKey { case id, term, meaning, surface }

    /// Elle yazılmış: kitaplık tek parça çözülüyor, eksik tek bir alan bütün
    /// masalları düşürür (`StoryGenerationManager`). `surface` yoksa sözlük
    /// biçimi kullanılır; bulunamayan yazılış vurgulanmaz, masal açılır.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        term = try container.decode(String.self, forKey: .term)
        meaning = try container.decodeIfPresent(String.self, forKey: .meaning) ?? ""
        surface = try container.decodeIfPresent(String.self, forKey: .surface) ?? term
    }
}

enum StoryTheme: String, CaseIterable, Codable {
    case fantasy = "fantasy"
    case space = "space"
    case jungle = "jungle"
    case hero = "hero"
    case underwater = "underwater"
    case custom = "custom"
    
    var displayName: String {
        switch self {
        case .fantasy: return "Sihirli Krallık"
        case .space: return "Uzay Macerası"
        case .jungle: return "Orman Macerası"
        case .hero: return "Süper Kahraman"
        case .underwater: return "Okyanus Sırları"
        case .custom: return "Özel Macera"
        }
    }
    
    // English theme names for API
    var englishName: String {
        switch self {
        case .fantasy: return "Magical Kingdom"
        case .space: return "Space Adventure"
        case .jungle: return "Jungle Adventure"
        case .hero: return "Superhero"
        case .underwater: return "Ocean Secrets"
        case .custom: return "Custom Adventure"
        }
    }
    
    var emoji: String {
        switch self {
        case .fantasy: return "🏰"
        case .space: return "🚀"
        case .jungle: return "🦁"
        case .hero: return "⚡"
        case .underwater: return "🐬"
        case .custom: return "✨"
        }
    }
    
    var color: Color {
        switch self {
        case .fantasy: return .purple
        case .space: return .blue
        case .jungle: return .green
        case .hero: return .orange
        case .underwater: return .cyan
        case .custom: return .pink
        }
    }
    
    var description: String {
        switch self {
        case .fantasy: return "Sihirli diyarları keşfedin ve efsanevi yaratıklarla tanışın"
        case .space: return "Kozmosu keşfedin ve yeni dünyalar keşfedin"
        case .jungle: return "Vahşi ormanları keşfedin ve harika hayvanlarla tanışın"
        case .hero: return "Süper kahraman olun ve dünyayı kurtarın"
        case .underwater: return "Derinlere dalın ve sualtı gizemlerini keşfedin"
        case .custom: return "Kendi benzersiz maceranızı yaratın"
        }
    }
    
    // Premium tema kontrolü
    var isPremium: Bool {
        switch self {
        case .jungle, .hero, .underwater, .custom:
            return true
        case .fantasy, .space:
            return false
        }
    }
    
    // Ücretsiz temalar
    static var freeThemes: [StoryTheme] {
        return [.fantasy, .space]
    }
    
    // Premium temalar
    static var premiumThemes: [StoryTheme] {
        return [.jungle, .hero, .underwater, .custom]
    }
}

enum StoryLanguage: String, CaseIterable, Codable {
    case turkish = "tr"
    case english = "en"
    case spanish = "es"
    case french = "fr"
    case german = "de"
    case italian = "it"
    case russian = "ru"
    case arabic = "ar"
    
    var displayName: String {
        switch self {
        case .turkish: return "Türkçe"
        case .english: return "İngilizce"
        case .spanish: return "İspanyolca"
        case .french: return "Fransızca"
        case .german: return "Almanca"
        case .italian: return "İtalyanca"
        case .russian: return "Rusça"
        case .arabic: return "Arapça"
        }
    }
    
    var flag: String {
        switch self {
        case .turkish: return "🇹🇷"
        case .english: return "🇬🇧"
        case .spanish: return "🇪🇸"
        case .french: return "🇫🇷"
        case .german: return "🇩🇪"
        case .italian: return "🇮🇹"
        case .russian: return "🇷🇺"
        case .arabic: return "🇸🇦"
        }
    }
    
    var narrationLanguage: String {
        switch self {
        case .turkish: "tr-TR"
        case .english: "en-US"
        default: rawValue
        }
    }

    var isRTL: Bool {
        return self == .arabic
    }
}

enum Gender: String, CaseIterable, Codable {
    case boy = "boy"
    case girl = "girl"
    case other = "other"
    
    var displayName: String {
        switch self {
        case .boy: return "Erkek"
        case .girl: return "Kız"
        case .other: return "Diğer"
        }
    }
    
    var icon: String {
        switch self {
        case .boy: return "figure.child"
        case .girl: return "figure.child"
        case .other: return "person"
        }
    }
}
