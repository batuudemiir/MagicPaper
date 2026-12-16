import Foundation
import StoryEngine

/// Bir masalı ürün çıktısı değil kitap yapan küçük metinler: ithaf ve künye.
///
/// "Bu masal İrem için yazıldı. 16 Ekim 2026, Cuma akşamı." ve
/// "MagicPaper Kitaplığı · İrem'in 12. masalı". Hepsi masalın zaten taşıdığı
/// bilgiden gelir (`createdAt`, sahibi, kitaplık); yeni bir şey saklanmaz.
enum StoryColophon {

    // MARK: - Sıra numarası

    /// Masalın, sahibinin masalları arasında yazıldığı sıraya göre kaçıncı
    /// olduğu. Kitaplıkta henüz olmayan masal (yeni yazılan) sona eklenir.
    ///
    /// Sayı `createdAt`'ten çıkarılır, saklanmaz: senkron eski bir masalı
    /// getirirse yerine oturur. Silinen masal sonrakileri bir öne alır;
    /// raftaki kitap sayısıyla tutarlı kalsın diye bu bilinçli.
    static func ordinal(of story: Story, among stories: [Story]) -> Int {
        let siblings = stories.filter { sameOwner($0, story) && $0.id != story.id }
        let earlier = siblings.filter { precedes($0, story) }
        return earlier.count + 1
    }

    /// Aynı çocuğun masalı mı: kimlik varsa kimlikle, eski masallarda adla.
    private static func sameOwner(_ a: Story, _ b: Story) -> Bool {
        if let ida = a.childProfileID, let idb = b.childProfileID { return ida == idb }
        return !a.childName.isEmpty && a.childName == b.childName
    }

    /// Aynı anda yazılmış iki masal da her seferinde aynı sırada dursun.
    private static func precedes(_ a: Story, _ b: Story) -> Bool {
        a.createdAt != b.createdAt ? a.createdAt < b.createdAt : a.id.uuidString < b.id.uuidString
    }

    // MARK: - İthaf

    struct Dedication: Equatable {
        /// "Bu masal İrem için yazıldı."
        let line: String
        /// "16 Ekim 2026, Cuma akşamı"
        let date: String
        /// "Bir varmış, bir yokmuş…": ithafın üstündeki ritüel açılışı.
        var opening: String? = nil
    }

    /// Yalnızca bir çocuk için yazılmış masallarda: başlangıç kitapları ve
    /// sahipsiz masallar ithafsız kalır.
    static func hasDedication(_ story: Story) -> Bool {
        !story.childName.isEmpty && !SampleStoryRecognizer.isSample(story)
    }

    static func dedication(childName: String, date: Date,
                           calendar: Calendar = .current, language: StoryLanguage = .turkish) -> Dedication {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: language == .english ? "en_US" : "tr_TR")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        if language == .english {
            formatter.dateStyle = .full
            return Dedication(
                line: "This story was written for \(childName).",
                date: formatter.string(from: date))
        }
        formatter.dateFormat = "d MMMM yyyy, EEEE"
        let hour = calendar.component(.hour, from: date)
        return Dedication(
            line: "Bu masal \(childName) için yazıldı.",
            date: "\(formatter.string(from: date)) \(partOfDay(hour))"
        )
    }

    /// "akşamı": günün hangi bölümünde yazıldığı, tamlama ekiyle.
    private static func partOfDay(_ hour: Int) -> String {
        switch hour {
        case 5..<12: "sabahı"
        case 12..<18: "öğleden sonrası"
        case 18..<22: "akşamı"
        default: "gecesi"
        }
    }

    // MARK: - Ritüel kapıları (15 Aralık 2026)

    /// Masala her akşam aynı cümleyle girilir: ithafın üstünde
    /// "Bir varmış, bir yokmuş…". Metin değişmez; kapı okuyucunun yaprağındadır
    /// (`docs/superpowers/specs/2026-12-15-rituel-ve-tekrar-design.md`).
    ///
    /// İthafsız masallarda (klasik, başlangıç kitabı) yok; metni zaten bu
    /// cümleyle açılan masalda iki kez söylenmez.
    static func ritualOpening(for story: Story) -> String? {
        guard hasDedication(story) else { return nil }
        if let first = story.pages.first, ritualKey(first.text).hasPrefix("bir varmis") { return nil }
        return story.language == .english ? "Once upon a time…" : "Bir varmış, bir yokmuş…"
    }

    /// Masaldan aynı cümleyle çıkılır, künyenin üstünde:
    /// "Gökten üç elma düştü: biri anlatana, biri dinleyene, biri de İrem'e."
    /// İngilizcede karşılığı bir gelenek olmadığı için yok.
    static func ritualClosing(for story: Story) -> String? {
        guard hasDedication(story), story.language != .english else { return nil }
        if story.pages.contains(where: { ritualKey($0.text).contains("gokten uc elma") }) { return nil }
        let name = story.childName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return nil }
        let dative = TurkishGrammar.inflect(TurkishNoun(name, isProperNoun: true), into: .dative)
        return "Gökten üç elma düştü: biri anlatana, biri dinleyene, biri de \(dative)."
    }

    /// Karşılaştırma anahtarı: Türkçe küçük harf, aksansız, noktalamasız.
    private static func ritualKey(_ text: String) -> String {
        let folded = text.lowercased(with: Locale(identifier: "tr_TR"))
            .folding(options: .diacriticInsensitive, locale: Locale(identifier: "tr_TR"))
            .replacingOccurrences(of: "ı", with: "i")
        let kept = folded.unicodeScalars.map { CharacterSet.letters.contains($0) ? Character($0) : " " }
        return String(kept).split(separator: " ").joined(separator: " ")
    }

    // MARK: - Künye

    /// "MagicPaper Kitaplığı · İrem'in 12. masalı"
    static func colophon(childName: String, ordinal: Int, language: StoryLanguage = .turkish) -> String {
        if language == .english {
            return "MagicPaper Library · Story \(max(1, ordinal)) for \(childName)"
        }
        let nth = ordinal <= 1 ? "ilk" : "\(ordinal)."
        return "MagicPaper Kitaplığı · \(SeriesCopy.genitive(childName)) \(nth) masalı"
    }
}
