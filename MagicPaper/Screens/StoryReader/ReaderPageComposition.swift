import Foundation

enum ReaderPageComposition: Equatable {
    case scene, spot, text
    /// Resim bütün sayfa, yazı üstünde (27 Aralık 2026).
    case picture
}

/// Sayfanın iki yanı ve aradaki genişlik.
struct ReaderSides: Equatable {
    var leading: CGFloat = 0
    var trailing: CGFloat = 0
    /// Güvenli alanın genişliği.
    var width: CGFloat = 0
    var content: CGFloat { max(0, width - leading - trailing) }
}

/// Metne ayrılan alan önce gelir. Kararlar kâğıttan ve gerçek görünüm
/// ölçülerinden çıkar; ekran veya çocuğun adı üzerinden tahmin yapılmaz.
enum ReaderPageLayout {
    static func seekFraction(page: Int, count: Int) -> Double {
        guard count > 1 else { return 0 }
        return Double(min(max(page, 0), count - 1)) / Double(count - 1)
    }

    static func sceneHeight(width: CGFloat, height: CGFloat, readPoints: CGFloat, accessibility: Bool, upright: Bool = false) -> CGFloat {
        let fraction: CGFloat
        // Dik resmin yüzleri kısa şeritte kesilir; ona biraz daha yer.
        if accessibility { fraction = upright ? 0.32 : 0.20 }
        else if width > height { fraction = 0.26 }
        else if readPoints >= 26 { fraction = 0.34 }
        else { fraction = 0.40 }
        return max(0, min(width * 0.75, height * fraction))
    }

    /// Resim sayfayı dik ekranda kaplar. Yatayda açık kitap olur; en büyük yazı
    /// boylarında yazı kâğıda iner, resim üstte kalır.
    static func pictureFills(width: CGFloat, height: CGFloat, accessibility: Bool) -> Bool {
        !accessibility && height > width
    }

    /// Sayfa açık kitap mı: solda resim, sağda metin. Geniş yatay ekranda (açık iPhone Duo,
    /// iPad) her sayfa; yan yatan telefonda dik resim ve, en genişlerinde, sahne.
    static func opensAsBook(_ composition: ReaderPageComposition, width: CGFloat, height: CGFloat,
                            regular: Bool, accessibility: Bool) -> Bool {
        guard !accessibility else { return false }
        if composition == .picture { return width > height }
        guard width > height * 1.15 else { return false }
        return height >= 500 || (composition == .scene && regular)
    }

    /// Ferah sütunda (iPad, dik açık iPhone Duo) metin büyür: telefon boyundaki satırlar
    /// geniş kâğıtta kısa ve küçük kalıyordu. Yan yatan telefonda sayfa alçaktır, büyümez.
    static func readingScale(column: CGFloat, pageHeight: CGFloat) -> CGFloat {
        column >= 560 && pageHeight >= 500 ? 1.3 : 1
    }

    /// Sol sayfada kâğıdın ortasında duran küçük resmin kenarı.
    static func leftPageArtSide(half: CGFloat, room: CGFloat) -> CGFloat {
        max(0, min(half - 2 * MP.S.x7, room, 360))
    }

    /// Resimde yazıya ayrılan yer, sayfanın koordinatında. Resim 2:3 dikey çizilir; geniş
    /// sayfada üstü ve altı kesilince kenar da onunla kayar.
    static func pictureTextArea(_ picture: StoryPagePicture, page: CGSize, top: CGFloat, bottom: CGFloat) -> ClosedRange<CGFloat> {
        let art = max(page.height, page.width * 1.5)
        let edge = page.height / 2 + art * (CGFloat(picture.textEdge ?? 0.45) - 0.5)
        switch picture.text {
        case .top: return top...max(top, edge)
        case .bottom: return min(edge, page.height - bottom)...(page.height - bottom)
        }
    }

    /// Resmin üstündeki yazının boyları, büyükten küçüğe: ailenin seçtiği boy sığmazsa bir
    /// küçüğü denenir.
    /// iPad'de aynı oranı korumak için büyür.
    static func pictureTextSizes(chosen: CGFloat, wide: Bool) -> [CGFloat] {
        ([chosen] + MP.ReadSize.allCases.map(\.points).filter { $0 < chosen }.sorted(by: >)).map { $0 * (wide ? 1.6 : 1) }
    }

    /// Resim sayfadan genişse kesilen payın hangi yandan alınacağı.
    static func pictureOffset(image: CGSize, page: CGSize, focusX: Double) -> CGFloat {
        guard image.width > 0, image.height > 0 else { return 0 }
        let scale = max(page.width / image.width, page.height / image.height)
        return (image.width * scale - page.width) * (0.5 - min(max(focusX, 0), 1))
    }

    /// Dik resim kısa şeritte dururken (en büyük yazı boyları) dikey kayma: yazıya ayrılan boş gök
    /// değil, resmin dolu yarısı görünür.
    static func pictureLift(image: CGSize, page: CGSize, picture: StoryPagePicture?) -> CGFloat {
        guard let picture, image.width > 0, image.height > 0 else { return 0 }
        let height = image.height * max(page.width / image.width, page.height / image.height)
        let cut = max(0, height - page.height)
        // Şeridin ortası, resmin dolu yarısının ortasına gelir.
        let edge = CGFloat(picture.textEdge ?? 0.5)
        let middle = height * (picture.text == .top ? (1 + edge) / 2 : edge / 2)
        return cut / 2 - min(cut, max(0, middle - page.height / 2))
    }

    /// Üst kontrollerin (kapat, kalp, Aa) kapladığı yer ve altındaki nefes;
    /// metin bunun altından başlar. Güvenli alan bunun dışında.
    /// 26 Kasım 2026: 56 + 24 yerine kontrolün gerçek ölçüsü, metne yer kalsın.
    static let topChromeClearance: CGFloat = MPSpacing.xxs + MP.S.tapMin + MP.S.x4

    /// Metnin altında kalan pay: tepe ve üstündeki arkadaş (25 Aralık 2026).
    /// Yazı boyundan bağımsız: tepede yazı yok. Güvenli alan bunun dışında.
    static func bottomChromeClearance(compactHeight: Bool = false) -> CGFloat {
        ReaderPath.clearance(compact: compactHeight)
    }

    /// Kısa metnin üstüne düşen boşluk payı: küçük okurda metin %40 aşağıda, uzak
    /// ağaçların önünde; 7-10 yaşta roman sayfası gibi yukarıda başlar.
    static func liftShare(composition: ReaderPageComposition, layout: ReaderTextLayout) -> CGFloat {
        // Metin resminin yakınında durur; boşluk altta, ağaçların önünde kalır.
        guard composition == .text else { return 0.28 }
        return layout == .breath ? 0.4 : 0.12
    }

    /// Yaprak tam ekransa altta eksik kalan güvenli alan.
    static func missingBottomInset(readerSafeTop: CGFloat, readerSafeHeight: CGFloat,
                                   readerSafeBottom: CGFloat, pageBottom: CGFloat) -> CGFloat {
        guard readerSafeHeight > 0 else { return 0 }
        return min(max(0, pageBottom - readerSafeTop - readerSafeHeight), readerSafeBottom)
    }

    /// Yaprağın güvenli alanı okuyucununkinden kısa kalırsa (sayfa
    /// denetleyicisi yaprağa iletmezse) eksik kalan kadar. Uzun metin böylece
    /// sol üstteki kapat düğmesinin altına akmaz.
    static func missingTopInset(readerSafeTop: CGFloat, pageTop: CGFloat) -> CGFloat {
        max(0, readerSafeTop - max(pageTop, 0))
    }

    /// Yatay ekranda kamera kesiği: yaprak tam genişlikteyse satırların baş ve sonu
    /// kesiğin altında kalıyordu (26 Aralık 2026). Yaprağın yeri değil genişliği
    /// karşılaştırılır; sayfa kayarken yer değişir, boşluk oynamamalı.
    static func sideInsets(safe: ReaderSides, pageWidth: CGFloat, gutter: CGFloat) -> ReaderSides {
        let total = safe.leading + safe.trailing
        guard total > 0, safe.width > 0 else { return ReaderSides(leading: gutter, trailing: gutter, width: pageWidth) }
        let missing = min(max((pageWidth - safe.width) / total, 0), 1)
        return ReaderSides(leading: max(gutter, safe.leading * missing + MP.S.x4),
                           trailing: max(gutter, safe.trailing * missing + MP.S.x4), width: pageWidth)
    }

    static func spotSize(width: CGFloat, height: CGFloat, accessibility: Bool) -> CGSize {
        spotHeaderSize(width: width, pageHeight: height, contentHeight: height,
                       accessibility: accessibility)
    }

    /// A scrollable page keeps the normal art footprint even when chrome or large text needs more room.
    static func scrollingSpotSize(width: CGFloat, pageHeight: CGFloat) -> CGSize {
        let nominalContent = pageHeight - topChromeClearance
            - bottomChromeClearance()
        return spotHeaderSize(width: width, pageHeight: pageHeight,
                              contentHeight: max(nominalContent, MP.S.x10 * 5), accessibility: false)
    }

    static func spotNarrativeMinimumHeight(viewportHeight: CGFloat, artHeight: CGFloat) -> CGFloat {
        max(0, viewportHeight - artHeight - MP.S.x6)
    }

    /// The page sets the desired footprint; the remaining text column bounds it.
    static func spotHeaderSize(width: CGFloat, pageHeight: CGFloat, contentHeight: CGFloat,
                               accessibility: Bool) -> CGSize {
        guard !accessibility, width > 0, pageHeight > 0,
              contentHeight >= MP.S.x10 * 3 else { return .zero }
        let landscape = width > pageHeight
        guard !landscape || contentHeight >= MP.S.x10 * 5 else { return .zero }
        let fraction: CGFloat = landscape ? 0.20 : 0.28
        return CGSize(width: min(width, MP.S.x10 * 5),
                      height: min(pageHeight * fraction, contentHeight * 0.45))
    }
}
