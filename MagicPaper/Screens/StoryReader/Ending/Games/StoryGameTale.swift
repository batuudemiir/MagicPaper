import UIKit

/// Okunan masaldan oyuna geçenler: üç resim ve yeni kelimeler. Olmayan oyunu masala getirmez.
struct StoryGameTale: Equatable {
    struct Picture: Equatable {
        let art: StoryPageArt?
        let file: String?
        /// Sayfanın ilk cümlesi; resimler sıralanınca okunur.
        let sentence: String

        /// Arka planı olmayan küçük çizim; öbürleri kartı doldurur.
        var isSpot: Bool { art?.isSpot == true }

        func load(width: CGFloat) async -> UIImage? {
            if let art, art.isBundledSpot { return await ReaderImageLoader.shared.image(art: art, targetPixelWidth: width) }
            guard let file else { return nil }
            if let name = file.split(separator: ":").last, file.hasPrefix("game:") { return await StoryGameArt.load([String(name)], side: width)[String(name)] }
            return await ReaderImageLoader.shared.image(named: file, targetPixelWidth: width)
        }
    }

    struct Word: Equatable {
        let term: String
        let meaning: String
    }

    /// Baştan, ortadan, sondan; en az üç ayrı resim yoksa boş.
    var pictures: [Picture] = []
    /// Hecelenebilen en çok iki kelime.
    var words: [Word] = []

    init() {}

    /// `spells`: masal da uygulama da Türkçe; heceleme kuralı başka dile uymaz.
    init(story: Story, spells: Bool) {
        let keys = story.pages.map { page -> String? in
            if page.scene != nil { return nil }
            if let art = page.art, art.isBundledSpot { return art.bundledFileName }
            return page.imageFileName.flatMap { $0.isEmpty ? nil : $0 }
        }
        pictures = OrderGame.pages(from: keys).map { i in
            let page = story.pages[i]
            return Picture(art: page.art, file: page.imageFileName, sentence: StoryPreparationScript.firstSentence(of: page.text))
        }
        guard spells else { return }
        var seen = Set<String>()
        let own = story.pages.flatMap { $0.words ?? [] }
            .filter { TurkishSyllables.fits($0.term) && !$0.meaning.isEmpty && seen.insert($0.term).inserted }
            .map { Word(term: $0.term, meaning: $0.meaning) }
        words = own.isEmpty ? [StoryGameWords.word(of: story.id)].compactMap { $0 } : Array(own.prefix(2))
    }
}

/// Masallar'ın yeni kelimeleri: masal başına bir kelime (`game_words.json`). Kelime masalın
/// metninde geçer; test bakar.
enum StoryGameWords {
    struct Entry: Decodable {
        let id: UUID
        let tale, term, surface, meaning: String
    }

    static let all: [Entry] = {
        guard let url = Bundle.main.url(forResource: "game_words", withExtension: "json"), let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([Entry].self, from: data)) ?? []
    }()

    static func word(of story: UUID) -> StoryGameTale.Word? {
        all.first { $0.id == story }.map { .init(term: $0.term, meaning: $0.meaning) }
    }
}

extension StoryGameTale {
    /// Stüdyoda denenen oyunun masalı.
    static var studio: StoryGameTale {
        var tale = StoryGameTale()
        tale.pictures = [("mp-story-spot-paper-kite-r1", "Rüzgâr uçurtmayı dala taktı."), ("mp-story-spot-old-lantern-r1", "Hava kararınca feneri yaktılar."),
                         ("mp-story-spot-silver-bell-r1", "Zil çaldı, herkes eve döndü.")].map { Picture(art: nil, file: "game:" + $0.0, sentence: $0.1) }
        tale.words = [Word(term: "fener", meaning: "İçinde ışık yanan taşınır lamba"), Word(term: "pusula", meaning: "İbresi kuzeyi gösteren alet")]
        return tale
    }
}
