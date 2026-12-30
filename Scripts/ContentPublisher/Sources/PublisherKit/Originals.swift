import Foundation

/// Kapağın akıştaki yeri ve özeti. İmza akışın tamamını kapsadığı için
/// özet de imzalıdır: özeti tutmayan kapak yayımlanan kapak değildir.
public struct CoverReference: Codable, Equatable {
    public let path: String
    public let sha256: String

    public init(path: String, sha256: String) {
        self.path = path
        self.sha256 = sha256
    }
}

/// Tam sayfa resmin yazı ayarı. Uygulamanın `StoryPagePicture`'ı ile aynı.
public struct PictureSettings: Codable, Equatable {
    public enum Ink: String, Codable { case light, dark }
    public enum Side: String, Codable { case top, bottom }
    public let ink: Ink
    public let text: Side
    public var textEdge: Double?
    public var focusX: Double?
}

/// Akıştaki bir sayfa resmi. Uygulamanın `FeedOriginal.PageArt`'ı ile aynı.
public struct PageArtReference: Codable, Equatable {
    public let path: String
    public let sha256: String
    public let altText: String
    public let picture: PictureSettings
}

/// `illustrations.json`'dan okunan, dosyası yanında duran bir sayfa.
public struct PageArtSource {
    public let altText: String
    public let picture: PictureSettings
    public let data: Data
}

/// Bir MagicPaper Original masalı: `Content/Originals/<drafts|published>/<slug>/tale.json`.
/// Uygulamanın `FeedOriginal`'ı ile aynı alanlar. İkisini birlikte değiştirin.
public struct OriginalFile: Codable, Equatable {
    public let id: String
    public let slug: String
    public let title: String
    /// `bedtime` | `learning` | `adventure`
    public let mode: String
    public let ageMin: Int
    public let ageMax: Int
    public let minutes: Int
    public let summary: String
    public let characters: [String]
    public let pages: [String]
    public let publishDate: String
    /// `picture`: her sayfada tam ekran resim ve kısa yazı. Boşsa eski düzen.
    public let format: String?
    /// `download`: masal uygulamayla gelmez, telefona iner (30 Aralık 2026). Boşsa uygulamayla gelir.
    public let delivery: String?
    /// Kaynak dosyada yok; yayıncı akışa yazarken doldurur.
    public var cover: CoverReference?
    /// Yalnız inen masalda; yayıncı doldurur.
    public var art: [PageArtReference]?

    public var isDownloaded: Bool { delivery == "download" }

    public static let modes: Set<String> = ["bedtime", "learning", "adventure"]
    public static let maxCoverBytes = 1_500_000
    public static let minPages = 3

    public var words: Int { pages.reduce(0) { $0 + Self.wordCount($1) } }

    static func wordCount(_ text: String) -> Int { text.split(whereSeparator: \.isWhitespace).count }

    /// Sayfa başına kelime aralığı (`Content/Classics/WRITING_BRIEF.md`).
    public var wordsPerPage: ClosedRange<Int> { format == "picture" ? 2...30 : ageMin <= 4 ? 25...45 : 40...80 }

    /// CLAUDE.md "Dil": masal yazılır, üretilmez; hız ve yapay zeka anlatılmaz.
    static let bannedPattern = #"\b(anında|saniyeler içinde)\b|\b[Üü]ret|\b[Oo]luştur|[Yy]apay zeka"#

    /// Yazara Türkçe, her sorun ayrı satır. Boşsa masal yayımlanabilir.
    public func problems(folder: String, characters known: Set<String>, cover: Data?) -> [String] {
        var problems: [String] = []
        if UUID(uuidString: id) == nil { problems.append("id bir UUID değil") }
        if slug.range(of: #"^[a-z0-9]+(-[a-z0-9]+)*$"#, options: .regularExpression) == nil {
            problems.append("slug yalnız küçük harf, rakam ve tire olmalı: \(slug)")
        }
        if slug != folder { problems.append("slug (\(slug)) klasör adıyla (\(folder)) aynı değil") }
        for (name, text) in [("title", title), ("summary", summary)]
        where text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            problems.append("\(name) boş")
        }
        if let format, format != "picture" { problems.append("bilinmeyen biçim: \(format)") }
        if let delivery, delivery != "download" { problems.append("bilinmeyen delivery: \(delivery)") }
        if isDownloaded, format != "picture" { problems.append("inen masal resimli olmalı (format: picture)") }
        if !Self.modes.contains(mode) { problems.append("bilinmeyen mod: \(mode)") }
        if !(3...10).contains(ageMin) || !(3...10).contains(ageMax) || ageMin > ageMax {
            problems.append("yaş aralığı 3-10 içinde ve küçükten büyüğe olmalı: \(ageMin)-\(ageMax)")
        }
        if !StoryFile.isDay(publishDate) { problems.append("publishDate yyyy-MM-dd değil: \(publishDate)") }

        if pages.count < Self.minPages { problems.append("en az \(Self.minPages) sayfa olmalı, \(pages.count) var") }
        for (index, page) in pages.enumerated() {
            let count = Self.wordCount(page)
            if !wordsPerPage.contains(count) {
                problems.append("\(index + 1). sayfa \(count) kelime (\(wordsPerPage.lowerBound)-\(wordsPerPage.upperBound) olmalı)")
            }
            if page.components(separatedBy: "\n\n").count > 3 {
                problems.append("\(index + 1). sayfada 3'ten fazla paragraf var")
            }
        }
        let expected = Int((Double(words) / 40).rounded(.up))
        if minutes != expected { problems.append("minutes \(minutes), kelime sayısına göre \(expected) olmalı") }

        if characters.isEmpty { problems.append("characters boş") }
        for name in characters where !known.contains(name) {
            problems.append("WORLD.md'de olmayan karakter: \(name)")
        }

        let text = ([title, summary] + pages).joined(separator: "\n")
        if text.contains("\u{2014}") { problems.append("uzun tire (—) var") }
        if text.contains("{{") { problems.append("doldurulmamış yer tutucu var") }
        if let match = text.range(of: Self.bannedPattern, options: .regularExpression) {
            problems.append("dil kuralı: \"\(text[match])\" geçiyor (CLAUDE.md Dil)")
        }
        if text.unicodeScalars.contains(where: { $0.properties.isEmojiPresentation || $0.value == 0xFE0F }) { problems.append("emoji var") }

        if let cover {
            if cover.count > Self.maxCoverBytes { problems.append("kapak \(cover.count / 1024) KB, en çok 1500 KB") }
            if !cover.starts(with: [0xFF, 0xD8]) { problems.append("kapak JPEG değil") }
        } else {
            problems.append("kapak yok (cover.jpg)")
        }
        return problems
    }
}

/// `Content/Originals/WORLD.md`: markanın kanonu. Karakterler "## Karakterler"
/// altında birer "### Ad" başlığıdır; doğrulama adları buradan okur.
/// Başka bir mekânın kadrosu "## Karakterler: <mekân>" altında durur.
public enum WorldBook {
    public static func characters(in text: String) -> Set<String> {
        var inside = false
        var names: Set<String> = []
        for line in text.components(separatedBy: "\n") {
            if line.hasPrefix("## ") {
                let heading = line.trimmingCharacters(in: .whitespacesAndNewlines)
                inside = heading == "## Karakterler" || heading.hasPrefix("## Karakterler:")
                continue
            }
            if inside, line.hasPrefix("### ") {
                names.insert(String(line.dropFirst(4)).trimmingCharacters(in: .whitespacesAndNewlines))
            }
        }
        return names
    }
}

/// Yayımlanmış ya da onay bekleyen bir masal, kapağıyla.
public struct OriginalEntry {
    public let tale: OriginalFile
    public let cover: Data
    /// Yalnız inen masalda; öbürlerinin resmi uygulamadadır.
    public var art: [PageArtSource] = []
}

/// `Content/Originals` üzerindeki işler. Ajan yalnız `check` çalıştırır;
/// `approve` ve yayın Batuhan'ındır.
public enum OriginalLibrary {

    static func knownCharacters(repo: Repo) -> Set<String>? {
        guard let text = try? String(contentsOf: repo.world, encoding: .utf8) else { return nil }
        return WorldBook.characters(in: text)
    }

    /// Bir klasördeki masalın sorunları; boşsa geçer.
    static func problems(in folder: URL, known: Set<String>?) -> [String] {
        guard let known else { return ["WORLD.md yok: önce dünya kitabı (Content/Originals/README.md)"] }
        let tale: OriginalFile
        do {
            tale = try JSONDecoder().decode(OriginalFile.self, from: Data(contentsOf: folder.appendingPathComponent("tale.json")))
        } catch {
            return ["tale.json okunamadı: \(error)"]
        }
        let cover = try? Data(contentsOf: folder.appendingPathComponent("cover.jpg"))
        return tale.problems(folder: folder.lastPathComponent, characters: known, cover: cover)
            + narrationProblems(in: folder, pageCount: tale.pages.count)
            + (tale.isDownloaded ? pageArt(in: folder, pageCount: tale.pages.count).problems : [])
    }

    static let illustrationsFolder = "illustrations"
    static let illustrationsFile = "illustrations.json"

    private struct Illustrations: Decodable {
        struct Page: Decodable {
            let page: Int
            let file: String
            let altText: String
            let picture: PictureSettings
        }
        let pages: [Page]
    }

    /// Masalın sayfa resimleri, sırayla. Biri bile eksikse boş, nedeni `problems`'ta.
    static func pageArt(in folder: URL, pageCount: Int) -> (art: [PageArtSource], problems: [String]) {
        let list: Illustrations
        do {
            list = try JSONDecoder().decode(Illustrations.self, from: Data(contentsOf: folder.appendingPathComponent(illustrationsFile)))
        } catch {
            return ([], ["\(illustrationsFile) okunamadı: \(error)"])
        }
        guard list.pages.count == pageCount else {
            return ([], ["\(pageCount) sayfaya \(list.pages.count) resim var"])
        }
        var art: [PageArtSource] = []
        var problems: [String] = []
        for (index, page) in list.pages.enumerated() {
            let name = String(format: "page-%02d.jpg", index + 1)
            guard page.page == index + 1, page.file == name else {
                problems.append("\(index + 1). resmin sırası ya da adı yanlış")
                continue
            }
            if page.altText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { problems.append("\(name) açıklaması boş") }
            for value in [page.picture.textEdge, page.picture.focusX].compactMap({ $0 }) where !(0...1).contains(value) {
                problems.append("\(name) yazı ayarı 0 ile 1 arasında değil: \(value)")
            }
            guard let data = try? Data(contentsOf: folder.appendingPathComponent("\(illustrationsFolder)/\(name)")) else {
                problems.append("resim yok: \(name)")
                continue
            }
            if !data.starts(with: [0xFF, 0xD8]) { problems.append("\(name) JPEG değil") }
            if data.count > OriginalFile.maxCoverBytes { problems.append("\(name) \(data.count / 1024) KB, en çok 1500 KB") }
            art.append(PageArtSource(altText: page.altText, picture: page.picture, data: data))
        }
        return problems.isEmpty ? (art, []) : ([], problems)
    }

    /// İsteğe bağlı stüdyo seslendirmesi (20 Kasım 2026): `narration/page-01.m4a` … her sayfaya bir dosya.
    /// Klasör yoksa masal sessizdir, sorun değil; varsa eksiksiz olmalı.
    static let narrationFolder = "narration"

    static func narrationFileName(page: Int) -> String { String(format: "page-%02d.m4a", page) }

    static func narrationProblems(in folder: URL, pageCount: Int) -> [String] {
        let narration = folder.appendingPathComponent(narrationFolder)
        guard FileManager.default.fileExists(atPath: narration.path) else { return [] }
        let names = Set(((try? FileManager.default.contentsOfDirectory(atPath: narration.path)) ?? [])
            .filter { !$0.hasPrefix(".") })
        let expected = Set((1...max(pageCount, 1)).map(narrationFileName(page:)))
        var problems: [String] = []
        let missing = expected.subtracting(names).sorted()
        if !missing.isEmpty { problems.append("seslendirmede eksik sayfa: \(missing.joined(separator: ", "))") }
        let extra = names.subtracting(expected).sorted()
        if !extra.isEmpty { problems.append("seslendirmede fazla dosya: \(extra.joined(separator: ", "))") }
        for name in expected.intersection(names).sorted() {
            let data = try? Data(contentsOf: narration.appendingPathComponent(name), options: .mappedIfSafe)
            // MPEG-4 kabı: 4. bayttan sonra "ftyp".
            if data.map({ $0.count < 12 || $0[4..<8] != Data("ftyp".utf8) }) ?? true {
                problems.append("seslendirme \(name) m4a değil")
            }
        }
        return problems
    }

    static func isValidSlug(_ slug: String) -> Bool {
        slug.range(of: #"^[a-z0-9]+(-[a-z0-9]+)*$"#, options: .regularExpression) != nil
    }

    /// `drafts/<slug>`'ı denetler.
    public static func check(slug: String, repo: Repo) -> [String] {
        guard isValidSlug(slug) else { return ["geçersiz slug: \(slug)"] }
        return problems(in: repo.originalDrafts.appendingPathComponent(slug), known: knownCharacters(repo: repo))
    }

    /// Tüm taslakların sorunları, klasör adıyla.
    public static func checkAllDrafts(repo: Repo) -> [String] {
        let known = knownCharacters(repo: repo)
        return folders(in: repo.originalDrafts).flatMap { folder in
            problems(in: folder, known: known).map { "\(folder.lastPathComponent): \($0)" }
        }
    }

    /// Yayımlanmış masalların hepsi, denetlenmiş. Biri bile bozuksa hiçbiri.
    public static func loadPublished(repo: Repo) throws -> [OriginalEntry] {
        let known = knownCharacters(repo: repo)
        var entries: [OriginalEntry] = []
        var problems: [String] = []
        for folder in folders(in: repo.originalsPublished) {
            let found = Self.problems(in: folder, known: known)
            guard found.isEmpty,
                  let tale = try? JSONDecoder().decode(OriginalFile.self, from: Data(contentsOf: folder.appendingPathComponent("tale.json"))),
                  let cover = try? Data(contentsOf: folder.appendingPathComponent("cover.jpg")) else {
                problems += found.map { "\(folder.lastPathComponent): \($0)" }
                continue
            }
            let art = tale.isDownloaded ? pageArt(in: folder, pageCount: tale.pages.count).art : []
            entries.append(OriginalEntry(tale: tale, cover: cover, art: art))
        }
        var ids: Set<String> = []
        for entry in entries where !ids.insert(entry.tale.id.uppercased()).inserted {
            problems.append("\(entry.tale.slug): id başka bir Original ile aynı")
        }
        guard problems.isEmpty else { throw PublishError.invalid(problems) }
        return entries
    }

    /// `drafts/<slug>` → `published/<slug>`: önce kopyalanır, yalnız `tale.json`, `cover.jpg`
    /// ve varsa `cover.svg`, `narration/`, `illustrations.json` ile `illustrations/`.
    /// `review.md` taşınmaz; git geçmişinde kalır.
    public static func approve(slug: String, repo: Repo, log: (String) -> Void = { print($0) }) throws {
        guard isValidSlug(slug) else { throw PublishError.message("geçersiz slug: \(slug)") }
        let draft = repo.originalDrafts.appendingPathComponent(slug)
        let found = check(slug: slug, repo: repo)
        guard found.isEmpty else { throw PublishError.invalid(found) }
        let target = repo.originalsPublished.appendingPathComponent(slug)
        guard !FileManager.default.fileExists(atPath: target.path) else {
            throw PublishError.message("published/\(slug) zaten var.")
        }
        let tale = try JSONDecoder().decode(OriginalFile.self, from: Data(contentsOf: draft.appendingPathComponent("tale.json")))
        let published = try loadPublished(repo: repo)
        if published.contains(where: { $0.tale.id.uppercased() == tale.id.uppercased() }) {
            throw PublishError.message("\(slug): id yayımlanmış bir Original ile aynı.")
        }
        try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        do {
            // cover.svg kapağın kaynağı (Claude çizer, COVER_GUIDE.md): varsa onunla birlikte gider.
            let svg = FileManager.default.fileExists(atPath: draft.appendingPathComponent("cover.svg").path)
            // narration/ stüdyo seslendirmesi: varsa sayfa dosyalarıyla birlikte gider.
            let narration = FileManager.default.fileExists(atPath: draft.appendingPathComponent(narrationFolder).path)
            // Sayfa resimleri: varsa listesiyle birlikte gider.
            let art = [illustrationsFile, illustrationsFolder].filter {
                FileManager.default.fileExists(atPath: draft.appendingPathComponent($0).path)
            }
            for name in ["tale.json", "cover.jpg"] + (svg ? ["cover.svg"] : []) + (narration ? [narrationFolder] : []) + art {
                try FileManager.default.copyItem(at: draft.appendingPathComponent(name), to: target.appendingPathComponent(name))
            }
        } catch {
            try? FileManager.default.removeItem(at: target)
            throw error
        }
        try FileManager.default.removeItem(at: draft)
        log("Onaylandı: \(tale.title) (published/\(slug)). Uygulamaya eklemek için: `python3 Scripts/ClassicsCatalog/build_classics_catalog.py`.")
    }

    static func folders(in directory: URL) -> [URL] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        return names.sorted().map { directory.appendingPathComponent($0) }.filter {
            var isDirectory: ObjCBool = false
            return FileManager.default.fileExists(atPath: $0.path, isDirectory: &isDirectory) && isDirectory.boolValue
        }
    }
}
