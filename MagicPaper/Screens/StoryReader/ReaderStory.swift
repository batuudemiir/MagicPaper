import SwiftUI

/// Okuyucunun gördüğü masal.
///
/// `Story`'nin yerine geçmez ve saklanmaz — okuyucu ekranda dururken yaşayan
/// bir izdüşümdür. Var olma sebebi tek bir satır: `Story.origin`
/// (`Models/Story.swift`) içinde `blueprintID`, `settingID`, `companionID`,
/// `discoveryID`, `fingerprint`, `catalogVersion` vardır. Yani okuyucuya bir
/// `Story` verildiğinde, motorun bütün iç sözlüğü bir property erişimi
/// uzaklıkta durur. Kimse bugün ona bakmıyor; mesele bakabilecek olması.
///
/// Sınır burada çizilir: okuyucuya geçen şey metin, görsel ve sayfa sırasıdır.
struct ReaderStory {
    let id: UUID
    let childProfileID: UUID?
    let title: String
    let childName: String
    let companionID: String?
    var openingPortrait: String? = nil
    let coverTone: MPWorldTone
    let accent: Color
    let symbol: String
    /// Masalın dünyası — dekorasyon ortamının ikincil sinyali.
    let world: MP.World
    /// Boyalı kapağın dünyası; bilinmiyorsa kâğıt kapak.
    let paintedWorld: MP.World?
    /// Kapak yaprağı, masalın sayfaları, ve kapanış yaprağı.
    let leaves: [ReaderLeaf]
    /// Kapak varlığının adı; kapak yaprağı yoksa `nil`.
    let coverAsset: String?
    let coverStyle: StoryCoverStyle
    let mosaicCover: MagicPaperCoverConfiguration?
    /// Görselli masalın kendi kapak dosyası (cihazda); set ya da Günlük kapağı
    /// varsa `nil`.
    var coverFile: String? = nil
    /// Kapaktan sonraki ithaf yaprağının metni; yaprak yoksa `nil`.
    let dedication: StoryColophon.Dedication?

    /// Gerçek masal sayfası sayısı — "3 / 8"deki 8.
    /// Kapanış yaprağı sayfa değildir, sayılmaz.
    let pageCount: Int
    /// Metnin sayfada dizilişi: 3-6 yaşta nefes satırları, 7-10'da paragraf
    /// ve sesli okumada cümle takibi (`ReaderTextLayout`).
    var textLayout: ReaderTextLayout = .paragraphs

    var isEmpty: Bool { pageCount == 0 }

    /// Sayfalardan önce kaç yaprak var: kapak, varsa ithaf.
    ///
    /// Sayfa numarası ile yaprak numarası artık aynı şey değil: kitabın kapağı
    /// 1. sayfa değildir. Bu kayma tek yerde söyleniyor ki künye, kayıtlı
    /// ilerleme ve gezinme aynı şeyi anlasın.
    var pageLeafOffset: Int { leaves.firstIndex { $0.page != nil } ?? 0 }

    func leafIndex(forPage page: Int) -> Int { page + pageLeafOffset }

    /// Sayfa kaydırıcısının önizlemesi: her masal sayfasının ilk sözcükleri.
    var pagePreviews: [String] {
        leaves.compactMap(\.page).map { page in
            let words = (page.paragraphs.first ?? "").split(separator: " ")
            let head = words.prefix(8).joined(separator: " ")
            return words.count > 8 ? head + "…" : head
        }
    }
}

/// Kitabın bir yaprağı.
///
/// Kapanış bir katman ya da sayfa üstü bir kart değil, gerçek bir yapraktır:
/// son sayfayı çevirerek varılır. Bir kitabın son yaprağı da böyledir. Bunun
/// üç karşılığı var — masalı bitiren hareket masalı anlatan hareketin aynısı
/// olur, "bitti" belirsiz kalmaz, ve okuyucu çocuk hâlâ resme bakarken kendini
/// kapatmaz.
enum ReaderLeaf: Identifiable {
    /// Kitabın kapağı — illüstrasyon, yay biçiminde başlık, marka satırı.
    case cover
    /// "Bu masal İrem için yazıldı." Kapaktan sonra, ilk sayfadan önce.
    case dedication
    case page(ReaderPage)
    case ending

    var id: String {
        switch self {
        case .cover:       return "cover"
        case .dedication:  return "dedication"
        case .page(let p): return "page-\(p.index)"
        case .ending:      return "ending"
        }
    }

    var page: ReaderPage? {
        if case .page(let p) = self { return p }
        return nil
    }

    var isEnding: Bool {
        if case .ending = self { return true }
        return false
    }

    var isCover: Bool {
        if case .cover = self { return true }
        return false
    }
}

/// Tek bir masal sayfası, dizilmeye hazır.
struct ReaderPage: Equatable {
    /// 0'dan başlayan sayfa sırası — masal sayfaları içinde.
    let index: Int
    /// Genelde boş: çevrimdışı motor sayfa başlığı yazmaz
    /// (`StoryEngineBridge/OfflineStoryMapper.swift`). Boşsa sayfa başlığa yer
    /// ayırmaz, düzen kapanır.
    let title: String
    /// Sayfanın kendi metni, paragraflara ayrılmış hâlde.
    let paragraphs: [String]
    /// Çizimin dosya adı. Yoksa sayfa metin sayfasıdır — ki ürünün bugünkü
    /// yaygın hâli budur, istisnası değil.
    let imageRef: String?
    /// VoiceOver'ın çizim için okuyacağı şey. Görsel yoksa `nil`.
    let imageLabel: String?
    /// Sayfanın sahne yönergesi (motorun `visualScene`'i).
    ///
    /// Ekranda hiç gösterilmez — İngilizce yazılmış, okura ait olmayan bir
    /// metin. Yalnızca sınıflandırılır: sayfa başına ortam sinyali veren tek
    /// şey bu, ve bugüne kadar hiçbir yerde okunmuyordu.
    let sceneHint: String
    /// Görselli kitabın hazır sahnesi (B2). Varsa `imageRef`'in yerine çizilir.
    var scene: ResolvedScene? = nil
    /// Sayfanın yeni kelimeleri (FAZ 17). Eski masallarda boş.
    var words: [StoryWord] = []
    var art: StoryPageArt? = nil
    var reading: StoryPageReading? = nil

    var composition: ReaderPageComposition {
        if scene != nil { return .scene }
        guard imageRef != nil || art?.isBundledSpot == true else { return .text }
        if art?.isSpot == true { return .spot }
        return art?.picture == nil ? .scene : .picture
    }

    /// Sayfada çizim var mı — dosyadan ya da hazır sahneden.
    var hasIllustration: Bool { imageRef != nil || scene != nil || art?.isBundledSpot == true }

    /// Sayfanın tamamı, tek parça. VoiceOver sayfayı dört parça hâlinde değil,
    /// sürekli bir metin olarak okusun diye.
    var spokenText: String { paragraphs.joined(separator: "\n\n") }

    var isBlank: Bool { paragraphs.isEmpty && !hasIllustration }
}

// MARK: - Story → ReaderStory

extension ReaderStory {

    /// Masal yazılırken arka planda çağrılır. İthafın tarihi, açılış cümlesi ve
    /// mozaik kapak ilk kullanımda yavaş; okuyucu açılırken ana iş parçacığını
    /// tutup araya boş kâğıt sokuyordu (23 Aralık 2026, `sample` ile ölçüldü).
    static func warmUp(_ story: Story) {
        Task.detached(priority: .utility) {
            _ = StoryColophon.dedication(childName: story.childName, date: story.createdAt, language: story.language)
            _ = StoryColophon.ritualOpening(for: story)
            _ = story.mpMosaicCover
        }
    }

    init(from story: Story) {
        self.id = story.id
        self.childProfileID = story.childProfileID
        self.title = story.title
        self.childName = story.childName
        self.companionID = story.origin?.companionID
        self.coverTone = story.mpMode?.tone ?? .sky
        self.accent = story.mpAccent
        self.symbol = story.mpSymbol
        self.world = story.mpWorld
        self.paintedWorld = story.mpPaintedWorld

        // Takılı kalmış eski masal metin masalı olarak açılır: asla gelmeyecek
        // bir çizimi okuyucu beklemesin.
        let textOnly = story.opensAsTextOnly
        let pages = story.pages.enumerated().map { index, page in
            let scene = textOnly ? nil : ResolvedScene.resolve(page.scene, illustration: story.illustration)
            let art = textOnly ? nil : page.art
            let invalidBundlePin = art?.hasBundledMetadata == true && art?.isBundledSpot != true
            let imageRef = textOnly || invalidBundlePin ? nil : ReaderStory.imageRef(for: page)
            return ReaderPage(
                index: index,
                title: page.title,
                paragraphs: ReaderStory.paragraphs(of: page.text, typesetQuotes: story.language == .turkish),
                imageRef: imageRef,
                // Hazır sahnenin Türkçe tarifi; `visualScene` İngilizce olduğu
                // için hiçbir zaman okunmaz (aşağıdaki `imageLabel`).
                imageLabel: scene?.altText ?? (imageRef == nil && art?.isBundledSpot != true ? nil : (art?.description ?? ReaderStory.imageLabel(for: page, in: story, at: index))),
                sceneHint: page.imagePrompt,
                scene: scene,
                words: page.words ?? [],
                art: art,
                reading: page.reading
            )
        }

        if IllustratedBookAccess.isEnabled(), !textOnly,
           !pages.contains(where: \.hasIllustration), let companionID = story.origin?.companionID {
            openingPortrait = CompanionPortraitCatalog.assetName(for: companionID)
        }
        self.pageCount = pages.count
        self.textLayout = ReaderTextLayout(ageBand: story.origin?.ageBand)
        
        // Kapak her kitabın ilk yaprağı (26 Kasım 2026, Batuhan): rafta
        // görünen kapak okuyucuda da ilk sayfa. Önce setin teslim edilmiş
        // kapağı (`mpKitCoverAsset`, Kitaplık'la aynı sıra), sonra Günlük
        // kapağı, sonra görselli masalın kendi kapak dosyası; hiçbiri yoksa
        // masalın kendi kâğıt mozaiği.
        let cover = story.mpKitCoverAsset ?? story.mpDefaultCoverAsset
        self.coverAsset = cover
        self.coverStyle = story.mpCoverStyle
        let file = cover == nil && story.mpCoverStyle == .illustrated
            ? [story.coverImageFileName, story.coverImageUrl].compactMap { $0 }.first { !$0.isEmpty }
            : nil
        self.coverFile = file
        self.mosaicCover = cover == nil ? story.mpMosaicCover : nil
        let hasCoverLeaf = true
        // İthaf kapağın arkasındadır: kapaksız (görselli) masal ithafla
        // açılmasın, boş masal da ithaf taşımasın.
        let dedicated = hasCoverLeaf && !pages.isEmpty && StoryColophon.hasDedication(story)
        var dedication = dedicated
            ? StoryColophon.dedication(childName: story.childName, date: story.createdAt, language: story.language)
            : nil
        dedication?.opening = StoryColophon.ritualOpening(for: story)
        self.dedication = dedication
        self.leaves = (hasCoverLeaf ? [ReaderLeaf.cover] : [])
            + (dedicated ? [ReaderLeaf.dedication] : [])
            + pages.map(ReaderLeaf.page)
            + [.ending]
    }

    /// Metni paragraflara böler.
    ///
    /// Motor metni boş satırla ayırıyor ama `lineSpacing` tek başına paragrafı
    /// satırdan ayırt edemez — hepsi aynı aralıkta akar ve diyalog gövdenin
    /// içinde kaybolur. Paragrafları ayrı ayrı dizmek, konuşmayı balonsuz ve
    /// ikinci bir yazı stili olmadan ayıran şeydir (§15).
    static func paragraphs(of text: String, typesetQuotes: Bool = true) -> [String] {
        text.replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .split(whereSeparator: \.isEmpty)
            .map { lines in
                let paragraph = lines.joined(separator: " ")
                return typesetQuotes ? typographicQuotes(paragraph) : paragraph
            }
    }

    /// Düz tırnak (") kâğıtta daktilo gibi duruyor (9 Aralık incelemesi):
    /// açılan “, kapanan ” olur. Boşluktan ya da satır başından sonra gelen
    /// tırnak açar, gerisi kapatır. Karakter sayısı değişmez; sesli okuma ve
    /// kelime işaretleri aynı aralıkları kullanır.
    static func typographicQuotes(_ text: String) -> String {
        guard text.contains("\"") else { return text }
        var out = ""
        var previous: Character?
        for ch in text {
            if ch == "\"" {
                let opens = previous == nil || previous!.isWhitespace || "([{—–-".contains(previous!)
                out.append(opens ? "\u{201C}" : "\u{201D}")
            } else {
                out.append(ch)
            }
            previous = ch
        }
        return out
    }

    /// Hangi dosya adının yükleneceği.
    ///
    /// `imageFileName` önce denenir. Eski okuyucu tersini yapıyordu
    /// (`imageUrl ?? imageFileName`) ve sonucu *dosya adı* bekleyen bir
    /// yükleyiciye veriyordu: gerçek bir uzak URL taşıyan her sayfa sessizce
    /// görselsiz kalıyordu. Motorun ürettiği masallarda iki alan da aynı
    /// değeri taşıdığı için bu fark bugüne kadar görünmedi.
    static func imageRef(for page: StoryPage) -> String? {
        if let file = page.imageFileName, !file.isEmpty { return file }
        if let url = page.imageUrl, !url.isEmpty { return url }
        return nil
    }

    /// Çizimin sesli karşılığı.
    ///
    /// `imagePrompt` burada kullanılmaz ve bu kasıtlıdır. Alan, motorun
    /// `visualScene`'ini taşır ve İngilizce yazılmış sahne yönergesidir —
    /// "child pausing mid-step at the edge of the place". Alt metin gibi
    /// görünür, alt metin değildir: VoiceOver'a verilseydi Türkçe bir masalın
    /// ortasında İngilizce sahne notu okunurdu.
    ///
    /// Görsel yoksa etiket de yok. Metin sayfasında tarif edilecek bir şey
    /// yoktur; uydurulan her cümle gürültüdür.
    static func imageLabel(for page: StoryPage, in story: Story, at index: Int) -> String? {
        guard imageRef(for: page) != nil else { return nil }
        let name = story.title.isEmpty ? "Masal" : story.title
        return "\(name), sayfa \(index + 1) çizimi"
    }
}
