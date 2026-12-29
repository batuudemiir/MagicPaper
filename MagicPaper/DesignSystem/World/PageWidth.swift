import Foundation

/// Sayfanın yerleşimi eldeki genişliğe bakar, cihaz adına değil: açık iPhone Duo,
/// iPad ve iPad'de yan yana pencere aynı kuraldan geçer (30 Aralık 2026).
enum PageWidth {
    /// Yazı, düğme ve satırların sütunu; geniş ekranda ortada durur.
    static let textColumn: CGFloat = 600
    /// Kapak ızgarasının sütunu.
    static let shelfColumn: CGFloat = 920
    /// Alt çubuğun en geniş hâli; sekmeler birbirinden kopmasın.
    static let bar: CGFloat = 480

    /// Sütunu ortalayan yan boşluk; telefonda `screenH`.
    static func gutter(_ page: CGFloat, column: CGFloat = textColumn) -> CGFloat {
        max(MPSpacing.screenH, (page - column) / 2)
    }

    /// Yan yana kapak sayısı. En büyük yazıda yarısı: dar sütunda etiket kesilir.
    static func coverColumns(content: CGFloat, largeText: Bool) -> Int {
        let count = content < 500 ? 3 : content < 800 ? 4 : 6
        return largeText ? (count + 1) / 2 : count
    }

    static func coverWidth(page: CGFloat, column: CGFloat, gap: CGFloat, largeText: Bool) -> CGFloat {
        let content = max(0, page - 2 * gutter(page, column: column))
        let count = CGFloat(coverColumns(content: content, largeText: largeText))
        return max(0, (content - gap * (count - 1)) / count)
    }

    /// Tepe dünyasında bir birim, nokta. En geniş telefona (440) kadar genişlikten gelir;
    /// daha geniş ekranda boy da sayılır, yoksa bulutlar ekranın üstünde kalır.
    static func worldUnit(_ size: CGSize) -> CGFloat {
        min(size.width / 282, max(size.height / 500, 440 / 282))
    }
}
