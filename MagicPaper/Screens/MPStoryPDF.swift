import UIKit
import SwiftUI
import OSLog

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.magicpaper.kids", category: "MPStoryPDF")

/// `.sheet(item:)` `Identifiable` istediği için üretilen PDF bu tiple taşınır.
struct MPExportFile: Identifiable {
    let id = UUID()
    let url: URL
}

/// Masal → PDF motoru.
/// Tasarımda "Yazdır veya PDF indir" tanımlıydı ama prototipte yalnızca toast
/// gösteriliyordu; bu tip gerçek, paylaşılabilir bir kitap üretir.
enum MPStoryPDF {

    /// A5 dikey (kitap oranı), 72 dpi punto biriminde. Kesim boyu: baskıda
    /// sayfanın kesildikten sonraki hâli (`MPPrintSpec`).
    private static let pageSize = CGSize(width: 420, height: 595)

    /// Baskıya hazır mı çiziliyor (Faz 12). Görev yerel: aynı anda çizilen
    /// iki PDF birbirinin ayarını görmez.
    @TaskLocal static var printSpec: MPPrintSpec?

    /// Kâğıdı sayfanın tamamına (baskıda taşma payıyla) serer. Baskıda önce
    /// kesim işaretleri çizilir, sonra çizim kesim kutusunun köşesine kayar;
    /// sayfa fonksiyonları hep `pageSize` içinde çizer ve farkı bilmez.
    private static func beginPage(_ context: UIGraphicsPDFRendererContext, fill: UIColor) {
        guard let spec = printSpec else {
            context.beginPage()
            fill.setFill()
            context.cgContext.fill(CGRect(origin: .zero, size: pageSize))
            return
        }
        context.beginPage(withBounds: spec.mediaBox(trim: pageSize), pageInfo: spec.pageInfo(trim: pageSize))
        let cg = context.cgContext
        fill.setFill()
        cg.fill(spec.bleedBox(trim: pageSize))
        spec.drawCropMarks(in: cg, trim: pageSize)
        cg.translateBy(x: spec.offset, y: spec.offset)
    }
    private static let margin: CGFloat = 40

    private static func displayFont(_ size: CGFloat, weight: UIFont.Weight = .bold) -> UIFont {
        UIFont(name: "Nunito-Black", size: size) ?? .systemFont(ofSize: size, weight: weight)
    }

    private static func bodyFont(_ size: CGFloat) -> UIFont {
        UIFont(name: "Nunito-SemiBold", size: size) ?? .systemFont(ofSize: size, weight: .medium)
    }

    private static let ink = UIColor(MPColor.textPrimary)
    private static let muted = UIColor(MPColor.textSecondary)
    private static let paper = UIColor(MPColor.readerDayBackground)

    /// Tek masalı PDF'e basar ve geçici dosya URL'si döndürür.
    static func makePDF(for story: Story) async -> URL? {
        await makePDF(stories: [story], fileName: fileName(for: story.title))
    }

    /// Birden çok masalı tek kitapta toplar (35 · Masal kitabı).
    /// `bookTitle` verilirse kitabın kendi kapağı en başa basılır.
    ///
    /// Görselli kitabın sahneleri (B2) önce ana iş parçacığında görüntüye
    /// çevrilir — `ImageRenderer` bunu ister — sonra çizim burada, arka planda
    /// sürer.
    static func makePDF(stories: [Story], fileName: String, bookTitle: String? = nil,
                        print spec: MPPrintSpec? = nil, yearbook: MPYearbook? = nil) async -> URL? {
        guard !stories.isEmpty else { return nil }
        let scenes = await MainActor.run { sceneImages(for: stories) }
        // Künyedeki sıra numarası kitaplıktan; kitaplık ana iş parçacığında.
        let ordinals = await MainActor.run {
            let library = StoryGenerationManager.shared.stories
            return Dictionary(uniqueKeysWithValues: stories.map {
                ($0.id, StoryColophon.ordinal(of: $0, among: library))
            })
        }

        let bounds = spec?.mediaBox(trim: pageSize) ?? CGRect(origin: .zero, size: pageSize)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        do {
            try $printSpec.withValue(spec) {
            try renderer.writePDF(to: url) { context in
                if let yearbook {
                    drawBookCover(yearbook.title, stories: [], context: context)
                    drawYearSummary(yearbook, context: context)
                } else if let bookTitle {
                    drawBookCover(bookTitle, stories: stories, context: context)
                }
                for story in stories {
                    drawCover(story, context: context)
                    let dedicated = StoryColophon.hasDedication(story) && !story.pages.isEmpty
                    if dedicated { drawDedication(story, context: context) }
                    for (index, page) in story.pages.enumerated() {
                        drawPage(page, number: index + 1, total: story.pages.count,
                                 scene: scenes[page.id], context: context)
                    }
                    if dedicated {
                        drawColophon(story, ordinal: ordinals[story.id] ?? 1, context: context)
                    }
                }
            }
            }
            return url
        } catch {
            logger.error("PDF yazılamadı: \(error.localizedDescription, privacy: .private)")
            return nil
        }
    }

    // MARK: - Sayfa çizimi

    /// Kitabın kapağı: "İrem'in Masal Kitabı" ve içindekiler.
    private static func drawBookCover(_ title: String, stories: [Story], context: UIGraphicsPDFRendererContext) {
        beginPage(context, fill: paper)

        let width = pageSize.width - margin * 2
        var y: CGFloat = 140
        y += draw(title, font: displayFont(32), color: ink,
                  in: CGRect(x: margin, y: y, width: width, height: 200), alignment: .center) + 28
        for story in stories {
            y += draw(story.title, font: bodyFont(14), color: muted,
                      in: CGRect(x: margin, y: y, width: width, height: 60), alignment: .center) + 6
            if y > pageSize.height - margin * 3 { break }
        }
        _ = draw("MagicPaper", font: displayFont(13), color: muted,
                 in: CGRect(x: margin, y: pageSize.height - margin - 20,
                            width: width, height: 20), alignment: .center)
    }

    private static func drawCover(_ story: Story, context: UIGraphicsPDFRendererContext) {
        beginPage(context, fill: paper)

        let width = pageSize.width - margin * 2
        var y: CGFloat = 120

        y += draw(story.title, font: displayFont(30), color: ink,
                  in: CGRect(x: margin, y: y, width: width, height: 200), alignment: .center) + 16

        if !story.childName.isEmpty {
            let recipient = story.language == .english ? "For \(story.childName)" : "\(story.childName) için"
            y += draw(recipient, font: bodyFont(15), color: muted,
                      in: CGRect(x: margin, y: y, width: width, height: 40), alignment: .center) + 8
        }

        let count = story.pages.count
        let pageCount = story.language == .english ? (count == 1 ? "1 page" : "\(count) pages") : "\(count) sayfa"
        _ = draw(pageCount, font: bodyFont(13), color: muted,
                 in: CGRect(x: margin, y: y, width: width, height: 30), alignment: .center)

        _ = draw("MagicPaper", font: displayFont(13), color: muted,
                 in: CGRect(x: margin, y: pageSize.height - margin - 20,
                            width: width, height: 20), alignment: .center)
    }

    /// Yıllığın özet sayfası (Faz 12): sayılar değil, o yılın anıları. Bir
    /// satır sayı ("12 masal, 4 yer"), sonra yerler, dostlar, ilk ve son masal.
    private static func drawYearSummary(_ yearbook: MPYearbook, context: UIGraphicsPDFRendererContext) {
        beginPage(context, fill: paper)
        let width = pageSize.width - margin * 2
        var y: CGFloat = margin + 20
        y += draw(yearbook.summaryLine, font: displayFont(20), color: ink,
                  in: CGRect(x: margin, y: y, width: width, height: 80), alignment: .center) + 24
        for section in yearbook.sections {
            guard y < pageSize.height - margin * 3 else { break }
            y += draw(section.title, font: displayFont(14), color: muted,
                      in: CGRect(x: margin, y: y, width: width, height: 30), alignment: .left) + 6
            y += draw(section.lines.joined(separator: "\n"), font: bodyFont(12.5), color: ink,
                      in: CGRect(x: margin, y: y, width: width, height: pageSize.height - y - margin * 2),
                      alignment: .left, lineSpacing: 4) + 18
        }
        _ = draw("MagicPaper", font: displayFont(13), color: muted,
                 in: CGRect(x: margin, y: pageSize.height - margin - 20,
                            width: width, height: 20), alignment: .center)
    }

    /// İthaf sayfası: kapağın arkasında, sayfanın üçte birinde iki satır.
    private static func drawDedication(_ story: Story, context: UIGraphicsPDFRendererContext) {
        beginPage(context, fill: paper)

        let dedication = StoryColophon.dedication(childName: story.childName, date: story.createdAt, language: story.language)
        let width = pageSize.width - margin * 2
        var y = pageSize.height / 3
        // Ritüel açılışı (15 Aralık 2026): okuyucudaki ithaf yaprağıyla aynı.
        if let opening = StoryColophon.ritualOpening(for: story) {
            y += draw(opening, font: bodyFont(17), color: ink,
                      in: CGRect(x: margin, y: y, width: width, height: 60), alignment: .center) + 16
        }
        y += draw(dedication.line, font: italicBodyFont(17), color: ink,
                  in: CGRect(x: margin, y: y, width: width, height: 80), alignment: .center) + 12
        _ = draw(dedication.date, font: bodyFont(12), color: muted,
                 in: CGRect(x: margin, y: y, width: width, height: 30), alignment: .center)
    }

    /// Künye sayfası: kitabın son sayfası gibi, altta tek satır.
    private static func drawColophon(_ story: Story, ordinal: Int, context: UIGraphicsPDFRendererContext) {
        beginPage(context, fill: paper)

        let width = pageSize.width - margin * 2
        let y = pageSize.height - margin * 3
        muted.withAlphaComponent(0.4).setFill()
        context.cgContext.fill(CGRect(x: pageSize.width / 2 - 24, y: y - 16, width: 48, height: 0.5))
        // Ritüel kapanışı (15 Aralık 2026), künyenin üstünde.
        if let closing = StoryColophon.ritualClosing(for: story) {
            _ = draw(closing, font: bodyFont(12), color: muted,
                     in: CGRect(x: margin, y: y - 64, width: width, height: 40), alignment: .center)
        }
        _ = draw(StoryColophon.colophon(childName: story.childName, ordinal: ordinal, language: story.language),
                 font: bodyFont(12), color: muted,
                 in: CGRect(x: margin, y: y, width: width, height: 40), alignment: .center)
    }

    private static func italicBodyFont(_ size: CGFloat) -> UIFont {
        let base = bodyFont(size)
        guard let descriptor = base.fontDescriptor.withSymbolicTraits(.traitItalic) else { return base }
        return UIFont(descriptor: descriptor, size: size)
    }

    /// Sahne genişliği, punto. Sayfa metin sütunuyla aynı.
    private static let sceneWidth: CGFloat = 420 - 40 * 2

    /// Sayfa kimliği → sahnenin görüntüsü. 300 dpi'ye yakın basılsın diye 4×.
    @MainActor
    private static func sceneImages(for stories: [Story]) -> [UUID: UIImage] {
        var images: [UUID: UIImage] = [:]
        for story in stories {
            for page in story.pages {
                guard let scene = ResolvedScene.resolve(page.scene, illustration: story.illustration),
                      let image = StorySceneView.renderImage(scene, width: sceneWidth, scale: 4) else { continue }
                images[page.id] = image
            }
        }
        return images
    }

    private static func drawPage(_ page: StoryPage, number: Int, total: Int, scene: UIImage? = nil,
                                 context: UIGraphicsPDFRendererContext) {
        beginPage(context, fill: .white)

        let width = pageSize.width - margin * 2
        var y = margin

        // Görselli kitabın hazır sahnesi: sütun genişliğinde, 4:3.
        if let scene {
            let rect = CGRect(x: margin, y: y, width: width, height: width * 3 / 4)
            let path = UIBezierPath(roundedRect: rect, cornerRadius: 12)
            context.cgContext.saveGState()
            path.addClip()
            scene.draw(in: rect)
            context.cgContext.restoreGState()
            y += rect.height + 22
        } else if let file = page.imageUrl ?? page.imageFileName,
           let image = FileManagerService.shared.loadImage(fileName: file) {
            let side = min(width, 240)
            let rect = CGRect(x: (pageSize.width - side) / 2, y: y, width: side, height: side)
            let path = UIBezierPath(roundedRect: rect, cornerRadius: 18)
            context.cgContext.saveGState()
            path.addClip()
            image.draw(in: rect)
            context.cgContext.restoreGState()
            y += side + 22
        }

        if !page.title.isEmpty {
            y += draw(page.title, font: displayFont(17), color: ink,
                      in: CGRect(x: margin, y: y, width: width, height: 60), alignment: .left) + 10
        }

        let remaining = pageSize.height - y - margin - 24
        _ = draw(page.text, font: bodyFont(12.5), color: ink,
                 in: CGRect(x: margin, y: y, width: width, height: max(remaining, 40)),
                 alignment: .left, lineSpacing: 5)

        _ = draw("\(number) / \(total)", font: bodyFont(10), color: muted,
                 in: CGRect(x: margin, y: pageSize.height - margin, width: width, height: 16),
                 alignment: .center)
    }

    /// Metni verilen kutuya çizer, kapladığı yüksekliği döndürür.
    @discardableResult
    private static func draw(_ text: String, font: UIFont, color: UIColor,
                             in rect: CGRect, alignment: NSTextAlignment,
                             lineSpacing: CGFloat = 2) -> CGFloat {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        paragraph.lineSpacing = lineSpacing
        paragraph.lineBreakMode = .byWordWrapping

        let attributes: [NSAttributedString.Key: Any] = [
            .font: font, .foregroundColor: color, .paragraphStyle: paragraph
        ]
        let attributed = NSAttributedString(string: text, attributes: attributes)
        let bounding = attributed.boundingRect(
            with: CGSize(width: rect.width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)

        attributed.draw(with: rect, options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        return min(ceil(bounding.height), rect.height)
    }

    /// Dosya adı: Türkçe karakterler ve boşluklar temizlenir.
    static func fileName(for title: String) -> String {
        let base = title.folding(options: .diacriticInsensitive, locale: Locale(identifier: "tr_TR"))
            .replacingOccurrences(of: " ", with: "-")
            .filter { $0.isLetter || $0.isNumber || $0 == "-" }
        return (base.isEmpty ? "masal" : base) + ".pdf"
    }
}
