import Foundation

/// EMA Lightning'in metin tarafı (17 Aralık 2026): metni modelin harflerine çevirir,
/// parçalara böler, kare planını ve tohumlu gürültüyü üretir.
///
/// Ağ yok, ONNX yok: saf Swift, birim testleriyle `Tools/ema-tts/reference_infer.py`
/// ile karşılaştırılır. Kaynak: ozcancelik/ema-lightning-onnx `web/tts.js`
/// (Apache-2.0), satır satır.
enum EMAFrontend {
    // MARK: Kelime dağarcığı

    /// `ema-meta.json` sırası. Kimlik = dizideki yer.
    static let vocab: [String] = [
        "<pad>", "<unk>", " ", "!", "\"", "%", "&", "'", "(", ")", ",", "-", ".", "/", ":", ";", "?",
        "a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "n", "o", "p", "q", "r", "s",
        "t", "u", "v", "w", "x", "y", "z", "ç", "ö", "ü", "ğ", "ı", "ş",
    ]
    private static let ids: [Unicode.Scalar: Int64] = {
        var map: [Unicode.Scalar: Int64] = [:]
        for (index, symbol) in vocab.enumerated() where symbol.unicodeScalars.count == 1 {
            map[symbol.unicodeScalars.first!] = Int64(index)
        }
        return map
    }()

    static func ids(for piece: String) -> [Int64] {
        piece.unicodeScalars.map { ids[$0] ?? 1 }
    }

    // MARK: Ön işlem

    private static let turkish = Set("çğıöşüÇĞİÖŞÜ".unicodeScalars)
    private static let typography: [Unicode.Scalar: String] = [
        "’": "'", "‘": "'", "ʼ": "'", "´": "'", "`": "'",
        "“": "\"", "”": "\"", "„": "\"", "«": "\"", "»": "\"",
        "–": "-", "—": "-", "−": "-", "…": "...",
    ]

    private static func isUnsafe(_ s: Unicode.Scalar) -> Bool {
        switch s.value {
        case 0x00...0x08, 0x0B...0x1F, 0x7F...0x9F, 0x061C, 0x200E, 0x200F,
             0x202A...0x202E, 0x2066...0x2069: return true
        default: return false
        }
    }

    /// Metni modelin okuyacağı harf dizisine çevirir: sayılar söze, Türkçe küçük
    /// harf, aksan temizliği, dağarcık dışı her şey boşluk.
    static func normalize(_ text: String) -> String {
        alphabet(TurkishNumbers.spellOut(text))
    }

    /// `reference_infer.py` `alphabet()` (sayı söze çevirme hariç).
    static func alphabet(_ text: String) -> String {
        var typed = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            if isUnsafe(scalar) {
                typed.append(" ")
            } else if let replacement = typography[scalar] {
                typed.append(contentsOf: replacement.unicodeScalars)
            } else {
                typed.append(scalar)
            }
        }
        let lowered = String(typed)
            .replacingOccurrences(of: "İ", with: "i")
            .replacingOccurrences(of: "I", with: "ı")
            .lowercased()

        var out = String.UnicodeScalarView()
        for scalar in lowered.unicodeScalars {
            var pieces = [scalar]
            if !turkish.contains(scalar) {
                pieces = String(scalar).decomposedStringWithCompatibilityMapping.unicodeScalars
                    .filter { !isMark($0) }
            }
            if !pieces.isEmpty, pieces.allSatisfy({ ids[$0] != nil }) {
                out.append(contentsOf: pieces)
            } else {
                out.append(" ")
            }
        }
        return collapseSpaces(String(out))
    }

    private static func isMark(_ s: Unicode.Scalar) -> Bool {
        switch s.properties.generalCategory {
        case .nonspacingMark, .spacingMark, .enclosingMark: return true
        default: return false
        }
    }

    private static func collapseSpaces(_ text: String) -> String {
        text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }

    // MARK: Parçalayıcı

    struct Piece: Equatable {
        var text: String
        /// Parçadan sonra eklenecek sessizlik (saniye).
        var pause: Double
    }

    private static let cuts: [(NSRegularExpression, Double)] = [
        (try! NSRegularExpression(pattern: "[.!?]+[\"')]*(?= )"), 0.25),
        (try! NSRegularExpression(pattern: "[,;:](?= )"), 0.12),
        (try! NSRegularExpression(pattern: "\\S(?= )"), 0.12),
    ]

    /// `chunk()`: en çok `floor(min(250, 180 × hız))` harflik parçalar.
    static func chunk(_ text: String, speed: Float) -> [Piece] {
        let limit = Int(floor(min(250, 18 * 10 * Double(speed))))
        var pieces: [Piece] = []
        var rest = text.trimmingCharacters(in: .whitespaces) as NSString
        while rest.length > 0 {
            var cut = rest.length
            var pause = 0.0
            if rest.length > limit {
                cut = limit
                let head = rest.substring(to: min(rest.length, limit + 1))
                for (pattern, gap) in cuts {
                    let matches = pattern.matches(in: head, range: NSRange(location: 0, length: (head as NSString).length))
                    if let last = matches.last {
                        cut = last.range.location + last.range.length
                        pause = gap
                        break
                    }
                }
            }
            let piece = rest.substring(to: cut).trimmingCharacters(in: .whitespaces)
            rest = rest.substring(from: cut).trimmingCharacters(in: .whitespaces) as NSString
            if piece.unicodeScalars.contains(where: { $0.properties.isAlphabetic }) {
                pieces.append(Piece(text: finish(piece), pause: pause))
            }
        }
        if !pieces.isEmpty { pieces[pieces.count - 1].pause = 0 }
        return pieces
    }

    static func finish(_ piece: String) -> String {
        var core = Substring(piece)
        while let last = core.last, "\"')".contains(last) { core = core.dropLast() }
        if let last = core.last, ".!?".contains(last) { return piece }
        var trimmed = Substring(piece)
        while let last = trimmed.last, ",;:- ".contains(last) { trimmed = trimmed.dropLast() }
        return trimmed + "."
    }

    // MARK: Kelimeler ve kare planı

    /// Her harfin kelimesi ve o kelimenin ilk harfi. Boşluk sonraki kelimeye aittir.
    static func words(_ piece: String) -> (cw: [Int64], wstart: [Int]) {
        let chars = Array(piece.unicodeScalars)
        var starts: [Int] = []
        for (i, ch) in chars.enumerated() where ch != " " && (i == 0 || chars[i - 1] == " ") {
            starts.append(i)
        }
        if starts.isEmpty { starts = [0] }
        let bounds = [0] + starts.dropFirst() + [chars.count]
        var cw: [Int64] = []
        var wstart: [Int] = []
        for w in 0..<(bounds.count - 1) {
            for _ in bounds[w]..<bounds[w + 1] {
                cw.append(Int64(w))
                wstart.append(bounds[w])
            }
        }
        return (cw, wstart)
    }

    struct Plan {
        var frames: Int
        var fw: [Int64]
        var cg: [Float]
        var fg: [Float]
        /// Her kelimenin ilk karesi.
        var wordStartFrames: [Int]
    }

    static let maxWordFrames = 250
    static let maxFrames = 3000

    /// `plan()`: harf sürelerinden kare planı.
    static func plan(cw: [Int64], wstart: [Int], dur: [Float], speed: Float) -> Plan {
        let count = cw.count
        let nWords = Int(cw.last ?? 0) + 1
        let d = dur.map { $0 / speed }
        var sums = [Double](repeating: 0, count: nWords)
        for i in 0..<count { sums[Int(cw[i])] += Double(d[i]) }
        let counts = sums.map { min(maxWordFrames, max(1, Int(floor($0 + 0.5)))) }
        let frames = min(counts.reduce(0, +), maxFrames)

        var fw = [Int64](repeating: 0, count: frames)
        var fp = [Float](repeating: 0, count: frames)
        var wordStartFrames = [Int](repeating: frames, count: nWords)
        var f = 0
        outer: for w in 0..<nWords {
            for j in 0..<counts[w] {
                if f >= frames { break outer }
                if j == 0 { wordStartFrames[w] = f }
                fw[f] = Int64(w)
                fp[f] = Float(j) / Float(counts[w])
                f += 1
            }
        }

        let c = d.map { max($0, 1e-4) }
        var done = [Float](repeating: 0, count: count)
        var running: Float = 0
        for i in 0..<count { running += c[i]; done[i] = running }
        var total = [Float](repeating: 0, count: nWords)
        var wlen = [Float](repeating: 0, count: nWords)
        for i in 0..<count {
            total[Int(cw[i])] += c[i]
            wlen[Int(cw[i])] += 1
        }
        var woff = [Float](repeating: 0, count: nWords)
        if nWords > 1 {
            for w in 1..<nWords { woff[w] = woff[w - 1] + max(wlen[w - 1], 1) }
        }
        var cg = [Float](repeating: 0, count: count)
        for i in 0..<count {
            let w = Int(cw[i])
            let before = done[wstart[i]] - c[wstart[i]]
            let cp = min(1, max(0, (done[i] - before - 0.5 * c[i]) / max(total[w], 1e-8)))
            cg[i] = woff[w] + cp * max(wlen[w], 1)
        }
        let fg = (0..<frames).map { f -> Float in
            let w = Int(fw[f])
            return woff[w] + fp[f] * max(wlen[w], 1)
        }
        return Plan(frames: frames, fw: fw, cg: cg, fg: fg, wordStartFrames: wordStartFrames)
    }

    // MARK: Tohumlu gürültü (mulberry32 + Box-Muller, tts.js ile aynı)

    static func gaussian(seed: Int64, count: Int) -> [Float] {
        var a = UInt32(truncatingIfNeeded: seed)
        func uniform() -> Double {
            a = a &+ 0x6D2B79F5
            var t = a
            t = (t ^ (t >> 15)) &* (t | 1)
            t ^= t &+ ((t ^ (t >> 7)) &* (t | 61))
            return Double(t ^ (t >> 14)) / 4294967296.0
        }
        var out = [Float](repeating: 0, count: count)
        var i = 0
        while i < count {
            let r = (-2.0 * log(1.0 - uniform())).squareRoot()
            let th = 2.0 * Double.pi * uniform()
            out[i] = Float(r * cos(th))
            if i + 1 < count { out[i + 1] = Float(r * sin(th)) }
            i += 2
        }
        return out
    }

    // MARK: Cümleler (uyku masalı okuması)

    /// Okuyucu sayfasının bir cümlesi: sayfa metnindeki yeri, ardından gelecek
    /// sessizlik ve modelin her kelimesine düşen sayfa aralığı (vurgu için).
    struct Sentence: Equatable {
        var range: NSRange
        var text: String
        var pauseAfter: Double
        /// Modelin okuyacağı her kelime için sayfa metnindeki kelime aralığı (UTF-16).
        var wordRanges: [NSRange]
    }

    static let sentencePause = 0.5
    static let linePause = 0.8

    private static let sentenceEnd = try! NSRegularExpression(
        pattern: "(?<=[.!?…])[\"'”’)]*\\s+(?=[\"'“‘(]?[A-ZÇĞİÖŞÜ])")
    private static let token = try! NSRegularExpression(pattern: "\\S+")

    /// Sayfa metnini satırlara, satırları cümlelere böler. `"…musun?" diye
    /// fısıldadı.` tek cümle kalır (sonraki kelime büyük harfle başlamıyor).
    static func sentences(in text: String) -> [Sentence] {
        let ns = text as NSString
        var lines: [NSRange] = []
        ns.enumerateSubstrings(in: NSRange(location: 0, length: ns.length), options: .byLines) { _, range, _, _ in
            lines.append(range)
        }
        var result: [Sentence] = []
        for line in lines {
            var start = line.location
            var parts: [NSRange] = []
            for match in sentenceEnd.matches(in: text, range: line) {
                let end = match.range.location + match.range.length
                parts.append(NSRange(location: start, length: end - start))
                start = end
            }
            parts.append(NSRange(location: start, length: line.location + line.length - start))
            var lineSentences: [Sentence] = []
            for part in parts {
                let trimmed = trim(part, in: ns)
                guard trimmed.length > 0 else { continue }
                let sentenceText = ns.substring(with: trimmed)
                guard sentenceText.unicodeScalars.contains(where: { $0.properties.isAlphabetic }) else { continue }
                lineSentences.append(Sentence(range: trimmed, text: sentenceText,
                                              pauseAfter: sentencePause,
                                              wordRanges: wordRanges(in: trimmed, of: text)))
            }
            if !lineSentences.isEmpty { lineSentences[lineSentences.count - 1].pauseAfter = linePause }
            result += lineSentences
        }
        if !result.isEmpty { result[result.count - 1].pauseAfter = 0 }
        return result
    }

    private static func trim(_ range: NSRange, in ns: NSString) -> NSRange {
        var lo = range.location
        var hi = range.location + range.length
        let ws = CharacterSet.whitespacesAndNewlines
        while lo < hi, let s = Unicode.Scalar(ns.character(at: lo)), ws.contains(s) { lo += 1 }
        while hi > lo, let s = Unicode.Scalar(ns.character(at: hi - 1)), ws.contains(s) { hi -= 1 }
        return NSRange(location: lo, length: hi - lo)
    }

    /// Her sayfa kelimesi modelde kaç kelimeye dönüşüyorsa o kadar tekrarlanır
    /// ("3" → "üç" bir, "14:30" → "on dört otuz" üç kelime).
    private static func wordRanges(in range: NSRange, of text: String) -> [NSRange] {
        var out: [NSRange] = []
        for match in token.matches(in: text, range: range) {
            let word = (text as NSString).substring(with: match.range)
            let normalized = normalize(word)
            guard !normalized.isEmpty else { continue }
            let count = normalized.split(separator: " ").count
            out += Array(repeating: match.range, count: count)
        }
        return out
    }
}

/// Rakamları Türkçe söze çevirir (`normalizer-tr`'nin uygulamaya yeten küçük
/// parçası): "3" → "üç", "%50" → "yüzde elli", "14:30" → "on dört otuz",
/// "2,5" → "iki virgül beş", "1.000" → "bin".
enum TurkishNumbers {
    private static let ones = ["", "bir", "iki", "üç", "dört", "beş", "altı", "yedi", "sekiz", "dokuz"]
    private static let tens = ["", "on", "yirmi", "otuz", "kırk", "elli", "altmış", "yetmiş", "seksen", "doksan"]

    static func words(_ number: Int) -> String {
        if number == 0 { return "sıfır" }
        var parts: [String] = []
        var n = number
        let scales: [(Int, String)] = [(1_000_000_000, "milyar"), (1_000_000, "milyon"), (1_000, "bin")]
        for (value, name) in scales where n >= value {
            let count = n / value
            n %= value
            if value == 1_000 && count == 1 {
                parts.append(name)
            } else {
                parts.append(belowThousand(count) + " " + name)
            }
        }
        if n > 0 { parts.append(belowThousand(n)) }
        return parts.joined(separator: " ")
    }

    private static func belowThousand(_ n: Int) -> String {
        var parts: [String] = []
        let h = n / 100, t = (n / 10) % 10, o = n % 10
        if h > 0 { parts.append(h == 1 ? "yüz" : ones[h] + " yüz") }
        if t > 0 { parts.append(tens[t]) }
        if o > 0 { parts.append(ones[o]) }
        return parts.joined(separator: " ")
    }

    private static let thousands = try! NSRegularExpression(pattern: "(?<=\\d)\\.(?=\\d{3}(?!\\d))")
    private static let percent = try! NSRegularExpression(pattern: "%\\s?(?=\\d)")
    private static let decimal = try! NSRegularExpression(pattern: "(?<=\\d),(?=\\d)")
    private static let time = try! NSRegularExpression(pattern: "(?<=\\d):(?=\\d)")
    private static let digits = try! NSRegularExpression(pattern: "\\d+")

    static func spellOut(_ text: String) -> String {
        guard text.unicodeScalars.contains(where: { CharacterSet.decimalDigits.contains($0) }) else { return text }
        var s = replace(thousands, in: text, with: "")
        s = replace(percent, in: s, with: "yüzde ")
        s = replace(decimal, in: s, with: " virgül ")
        s = replace(time, in: s, with: " ")
        let ns = s as NSString
        var out = ""
        var last = 0
        for match in digits.matches(in: s, range: NSRange(location: 0, length: ns.length)) {
            out += ns.substring(with: NSRange(location: last, length: match.range.location - last))
            let raw = ns.substring(with: match.range)
            if let value = Int(raw), raw.count <= 12 {
                out += words(value)
            } else {
                out += raw.map { words(Int(String($0)) ?? 0) }.joined(separator: " ")
            }
            last = match.range.location + match.range.length
        }
        out += ns.substring(from: last)
        return out
    }

    private static func replace(_ regex: NSRegularExpression, in text: String, with template: String) -> String {
        regex.stringByReplacingMatches(in: text, range: NSRange(location: 0, length: (text as NSString).length),
                                       withTemplate: template)
    }
}
