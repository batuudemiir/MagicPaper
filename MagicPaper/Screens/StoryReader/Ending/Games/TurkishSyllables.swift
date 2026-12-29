import Foundation

/// Türkçe heceleme: her hecede bir ünlü olur, ünlüden önceki tek ünsüz o ünlüyle okunur.
enum TurkishSyllables {
    private static let vowels = Set("aeıioöuüâîûAEIİOÖUÜÂÎÛ")

    static func split(_ word: String) -> [String] {
        let letters = Array(word), spots = letters.indices.filter { vowels.contains(letters[$0]) }
        guard spots.count > 1 else { return word.isEmpty ? [] : [word] }
        var starts = [0]
        for (before, vowel) in zip(spots, spots.dropFirst()) {
            starts.append(vowel - before > 1 ? vowel - 1 : vowel)
        }
        return zip(starts, starts.dropFirst() + [letters.count]).map { String(letters[$0..<$1]) }
    }

    /// Heceden köprüye uyar mı: tek sözcük, 2-4 hece, yalnız harf.
    static func fits(_ word: String) -> Bool {
        word.allSatisfy(\.isLetter) && (2...4).contains(split(word).count)
    }
}
