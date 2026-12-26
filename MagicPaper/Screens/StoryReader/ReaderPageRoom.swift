import SwiftUI

/// Kıvrılarak gidilecek yaprak; `id` her istekte artar.
struct ReaderTurnRequest: Equatable {
    let id: Int
    let leaf: Int
}

/// Sayfanın çizilen ölçüleri (25 Aralık 2026). Sayfa yazar; tepe ağaçlarını ve
/// arkadaşın atlayacağı yeri, Aa paneli örttüğü payı buradan okur. Modelden ayrı
/// nesne: bir ölçü değişince bütün okuyucu yeniden çizilmesin.
@MainActor
final class ReaderPageRoom: ObservableObject {

    /// Metnin başı ve sonu, sayfanın koordinatında (sayfa tam ekrandır).
    struct TextSpan: Equatable {
        var top: CGFloat
        var bottom: CGFloat
        /// Metnin altında, tepenin payına kadar kalan boşluk.
        var open: CGFloat
    }

    @Published private(set) var text: [Int: TextSpan] = [:]
    @Published private(set) var art: [Int: ReaderArtSpot] = [:]
    /// Resmi çizilemeyen sayfalar: arkadaş oraya atlamaz.
    @Published private(set) var lostArt: Set<Int> = []

    func place(text span: TextSpan, page: Int) {
        if text[page] != span { text[page] = span }
    }

    func place(art spot: ReaderArtSpot?, page: Int) {
        if art[page] != spot { art[page] = spot }
        if spot != nil, lostArt.contains(page) { lostArt.remove(page) }
    }

    func loseArt(page: Int) {
        if !lostArt.contains(page) { lostArt.insert(page) }
    }

    // MARK: - Cümlelerin yeri

    /// Bir metin bloğunun ekrandaki yeri. Yayımlanmaz: yalnızca parmak basılı
    /// tutulunca okunur.
    struct Block {
        let frame: CGRect
        let paragraphs: [String]
        let paragraph: Int
        let range: Range<Int>
        let pitch: CGFloat
    }

    private var blocks: [Int: [Int: Block]] = [:]

    func place(block: Block, at index: Int, page: Int) {
        blocks[page, default: [:]][index] = block
    }

    func sentence(at point: CGPoint, page: Int) -> ReaderSentence? {
        guard let block = blocks[page]?.values.first(where: { $0.frame.insetBy(dx: -8, dy: -6).contains(point) }) else { return nil }
        return ReaderText.sentence(page: page, paragraphs: block.paragraphs, paragraph: block.paragraph, block: block.range,
                                   at: CGPoint(x: point.x - block.frame.minX, y: point.y - block.frame.minY),
                                   size: block.frame.size, pitch: block.pitch)
    }
}
