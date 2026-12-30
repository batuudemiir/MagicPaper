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
    /// `big`: Kitaplık'ın iri kapakları, telefonda iki sütun; geniş ekranda büyümez, çoğalır.
    static func coverColumns(content: CGFloat, largeText: Bool, big: Bool = false) -> Int {
        let count = big ? (content < 500 ? 2 : content < 700 ? 3 : content < 800 ? 4 : 5)
            : (content < 500 ? 3 : content < 800 ? 4 : 6)
        if big, content < 500 { return count }
        return largeText ? (count + 1) / 2 : count
    }

    /// Raf ve arama sayfalarının kapakları: iri kapaklar gibi, ama telefonda en büyük yazıda tek sütun.
    static func bookColumns(content: CGFloat, largeText: Bool) -> Int {
        largeText && content < 500 ? 1 : coverColumns(content: content, largeText: largeText, big: true)
    }

    static func coverWidth(page: CGFloat, column: CGFloat, gap: CGFloat, largeText: Bool, big: Bool = false) -> CGFloat {
        let content = max(0, page - 2 * gutter(page, column: column))
        let count = CGFloat(coverColumns(content: content, largeText: largeText, big: big))
        return max(0, (content - gap * (count - 1)) / count)
    }

    /// Yana kayan sıradaki kapağın eni: büyük yazıda kelime bölünmesin diye genişler, en geniş telefondaki boyda durur.
    static func rowCover(_ width: CGFloat, page: CGFloat, largeText: Bool) -> CGFloat {
        largeText ? (min(page, 440) * 0.6).rounded() : width
    }

    /// Üst satırın, iPad penceresinin düğmelerinden (`MPWindowButtons`) kaçmak için kayacağı pay.
    /// Tam ekranda köşe kendi küçük payını bildirir (22 nokta kadar); o düğme değildir.
    static func windowRoom(buttons: CGFloat, after gutter: CGFloat) -> CGFloat {
        buttons > 44 ? max(0, buttons + MPSpacing.sm - gutter) : 0
    }

    /// Tepe dünyasında bir birim, nokta. En geniş telefona (440) kadar genişlikten gelir;
    /// daha geniş ekranda boy da sayılır, yoksa bulutlar ekranın üstünde kalır.
    static func worldUnit(_ size: CGSize) -> CGFloat {
        let wide = size.width / 282
        return size.width <= 440 ? wide : min(wide, max(size.height / 620, 1.2))
    }

    /// Bulutların tepeden yüksekliği alçak bantta ne kadar kısalır: en yükseği (285 birim, kendi
    /// boyu 26) `room` içinde kalır. Yer varsa 1.
    static func cloudLift(room: CGFloat, unit: CGFloat) -> CGFloat {
        min(1, max(0, room / unit - 26) / 285)
    }

    /// Karşılamada ad ve yaş sorusunda tepede duran kitabın eni. Balonun altı ekranın 0,235'i,
    /// tepe 0,388'i: geniş ekranda kitap bu aralığa sığar.
    static func onboardingBook(_ size: CGSize) -> CGFloat {
        min(size.width * 64 / 282, (size.height * 0.153 + size.width * 0.0172 + 4) / 1.3)
    }
}
