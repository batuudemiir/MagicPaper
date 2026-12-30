import SwiftUI

/// Sayfanın kendi koordinatı; ölçüler buradan `ReaderPageRoom`'a yazılır.
private let pageSpace = "reader.page"

/// Ölçü, ait olduğu sayfayla birlikte: yeni sayfa aynı yere düşse de yeniden yazılır.
private struct PlacedPart: Equatable {
    let page: Int
    var part = 0
    var pitch: CGFloat = 0
    let frame: CGRect
}

/// Bir masal sayfası, dizilmiş hâlde.
///
/// Kart değil. Yuvarlak köşesi, kenar boşluğu içinde ikinci bir yüzeyi, gölgesi
/// yok — sayfanın kendisi baştan başa kâğıt, metin doğrudan onun üstünde. §7'nin
/// "sayfayı yuvarlak bir uygulama kartı gibi ele alma" dediği şey bu, ve sayfa
/// kıvrımının da çalışması için gereken şey aynı şey.
struct StoryPageView: View {

    let page: ReaderPage
    let theme: MP.ReadTheme
    let readSize: MP.ReadSize
    /// Satır aralığı ve kolay okuma (Okuma ayarları · Yazı).
    var spacing: MP.ReadSpacing = .normal
    var easyReading: Bool = false
    /// Nefes satırları (3-6 yaş) ya da paragraf ve cümle takibi (7-10).
    var layout: ReaderTextLayout = .paragraphs
    /// Metinde vurgulanan ad: masal çocuğa ait.
    var childName: String? = nil
    var openingPortrait: String? = nil
    /// Sesli okumada okunan yer (cümle takibi, yalnızca paragraf düzeninde).
    @ObservedObject private var spoken = MPSpokenPosition.shared
    @ObservedObject private var openWord = ReaderWordSelection.shared
    let folio: String?
    /// Alt künye görünür mü: yalnızca 7-10 yaşta, tepe çekilince (25 Aralık 2026).
    let showsFolio: Bool
    /// Masalın dünya rengi.
    let accent: Color
    /// Masalın dünya işareti; çağıranların ortak sunum sözleşmesinde kalır.
    let symbol: String
    /// Okuyucunun üst güvenli alanı (Dynamic Island). Yaprak bunu kendi
    /// güvenli alanında bulamazsa eksik kalanı ekler (26 Kasım 2026).
    var readerSafeTop: CGFloat = 0
    var readerSafeHeight: CGFloat = 0
    var readerSafeBottom: CGFloat = 0
    /// Yatay ekranda kamera kesiğinin payı.
    var readerSides = ReaderSides()
    /// Resmin duruşu; masal sonu ve okuma vakti sahnesinde hep yerinde.
    var rise: ReaderArtRise = .still
    /// Uyku masalı: resim kalkmaz, belirir.
    var night: Bool = false
    /// Uyku masalında Gece kâğıdının karanlığı: 0 akşam rengi, 1 gece.
    var nightfall: Double = 1
    /// Basılı tutulup dinlenen cümle, bu sayfadaysa.
    var held: ReaderSentence? = nil
    /// Çizilen ölçüler buraya yazılır.
    var room: ReaderPageRoom? = nil
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var verticalClass
    @Environment(\.horizontalSizeClass) private var sizeClass
    /// Masal sonunda sayfa kitaba çekilirken kelimeler tek tek uçar.
    @Environment(\.marksPageWords) private var marksWords
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1
    @State private var unavailableImageRef: String?
    /// Resmi kalkmış olan sayfa; kıvrım bitince aynı görünüm yeni sayfayı alır.
    @State private var risenPage: Int?

    private var illustrationKey: String? {
        page.imageRef ?? (page.art?.isBundledSpot == true ? page.art?.assetDigest : nil)
    }

    private var composition: ReaderPageComposition {
        if page.scene == nil, let key = illustrationKey, unavailableImageRef == key { return .text }
        return page.composition
    }

    /// Metnin üst boşluğu: üst kontroller + yaprağa ulaşmamış güvenli alan.
    private func topInset(_ geo: GeometryProxy) -> CGFloat {
        ReaderPageLayout.missingTopInset(readerSafeTop: readerSafeTop,
                                         pageTop: geo.frame(in: .global).minY)
            + ReaderPageLayout.topChromeClearance
    }

    /// Metnin iki yanı: kenar boşluğu, yatayda kamera kesiğinden az değil.
    private func sides(_ geo: GeometryProxy) -> ReaderSides {
        ReaderPageLayout.sideInsets(safe: readerSides, pageWidth: geo.size.width, gutter: StoryPageView.gutter)
    }

    private func bottomClearance(_ geo: GeometryProxy) -> CGFloat {
        ReaderPageLayout.bottomChromeClearance(compactHeight: verticalClass == .compact)
            + ReaderPageLayout.missingBottomInset(readerSafeTop: readerSafeTop, readerSafeHeight: readerSafeHeight,
                                                  readerSafeBottom: readerSafeBottom,
                                                  // Aa paneli sayfayı kaldırırken pay değişmez.
                                                  pageBottom: max(geo.frame(in: .global).minY, 0) + geo.size.height)
    }

    private func artLost() {
        unavailableImageRef = illustrationKey
        room?.loseArt(page: page.index)
    }

    /// Resim bütün sayfayı kaplıyor mu; değilse aynı resim üstte, metin kâğıtta.
    private func fillsPage(_ geo: GeometryProxy) -> Bool {
        composition == .picture && ReaderPageLayout.pictureFills(width: geo.size.width, height: geo.size.height,
                                                                 accessibility: typeSize.isAccessibilitySize)
    }

    /// Resim metnin üstünde, kenardan kenara.
    private var hasScene: Bool { composition == .scene || composition == .picture }

    var body: some View {
        ZStack {
            ReaderPaper(theme: theme)
            if theme == .night, nightfall < 1 {
                MP.C.Trail.dusk.opacity(1 - nightfall).accessibilityHidden(true)
            }

            GeometryReader { geo in
                if fillsPage(geo) {
                    picturePage(in: geo)
                } else if isSpread(geo) {
                    spread(in: geo)
                } else if composition == .spot && (typeSize.isAccessibilitySize || verticalClass == .compact) {
                    scrollingSpot(in: geo)
                } else {
                // Çizim kenardan kenara ve sayfanın en üstünden başlar; cam
                // kontroller onun üstünde yüzer. Metin kenar boşluğunda kalır.
                VStack(spacing: 0) {
                    if hasScene {
                        illustration(in: geo)
                            .overlay(alignment: .bottom) { PaperLip(theme: theme) }
                        Spacer(minLength: MP.S.x6)
                    }
                    if composition == .spot {
                        spotHeader(in: geo)
                    }
                    textColumn(in: geo)
                        .padding(.leading, sides(geo).leading)
                        .padding(.trailing, sides(geo).trailing)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // Resimsiz sayfada metin üst denetimlerin (kapat, kalp, Aa)
                // altından başlar; uzun metin kaydırılınca da kapatın altına akmaz.
                .padding(.top, hasScene ? 0 : topInset(geo))
                .padding(.bottom, bottomClearance(geo))
                }
            }

            folioLine
        }
        .coordinateSpace(.named(pageSpace))
        .task(id: riseKey) { await raiseArt() }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(pageAccessibilityLabel)
    }

    // MARK: - Resmin kalkışı

    private var riseKey: String { "\(page.index):\(rise == .ready)" }

    private func raiseArt() async {
        guard rise == .ready, risenPage != page.index else { return }
        typealias B = MP.M.ReaderBeat
        try? await Task.sleep(for: .seconds(night ? B.nightArtDelay : B.artDelay))
        guard !Task.isCancelled else { return }
        withAnimation(reduceMotion ? MP.M.easeOut : night ? MP.M.slow : MP.M.artRise) { risenPage = page.index }
    }

    /// Resim sayfaya alt kenarından bağlı: yatıktır, sayfa inince kalkar.
    private func raised<Art: View>(_ art: Art) -> some View {
        let up = rise == .still || risenPage == page.index
        return art
            .rotation3DEffect(.degrees(up || night || reduceMotion ? 0 : -86), axis: (x: 1, y: 0, z: 0),
                              anchor: .bottom, perspective: 0.45)
            .opacity(up ? 1 : 0)
    }

    /// Resmin yeri: arkadaş buraya atlar.
    private func reportsArt<Art: View>(_ art: Art) -> some View {
        let number = page.index
        return art.onGeometryChange(for: PlacedPart.self) { PlacedPart(page: number, frame: $0.frame(in: .named(pageSpace))) } action: { placed in
            let frame = placed.frame
            room?.place(art: frame.height > 0 ? ReaderArtSpot(base: CGPoint(x: frame.midX, y: frame.maxY), height: frame.height) : nil,
                        page: placed.page)
        }
    }

    /// Dış kenar boşluğu.
    ///
    /// `MPStoryPDF` A5'i 40/420 ≈ %9,5 ile basıyor; 393 puntoluk bir iPhone'da
    /// bu ~37 punto eder. `MP.S.x7` en yakın token ve her boyutta doğru okunuyor.
    static let gutter: CGFloat = MP.S.x7

    /// Satır uzunluğu sınırı.
    ///
    /// Geniş bir iPhone'da 20 kelimelik satırlar basılmasın diye: göz satır
    /// sonundan başına dönerken yerini kaybeder ve çocuk için bu, okumayı
    /// bırakma sebebidir.
    private var measure: CGFloat { readSize.points * 30 }

    // MARK: - Çizim

    @ViewBuilder
    private func illustration(in geo: GeometryProxy) -> some View {
        if let scene = page.scene {
            StorySceneView(scene: scene)
                .pagePiece(.scene(scene), bleeds: true)
                .frame(height: sceneHeight(in: geo))
                .frame(maxWidth: .infinity)
        } else {
            fileIllustration(in: geo)
        }
    }

    /// Hazır sahnenin yüksekliği (B2): sütun genişliğinde 4:3, ama hiçbir
    /// zaman normal yazıda kullanılabilir yüksekliğin %40'ından fazla değil. Kare kutuyu
    /// doldurmaz; metne yer bırakır (docs/B2_SCENE_LIBRARY_PLAN.md §5.2).
    private func sceneHeight(in geo: GeometryProxy) -> CGFloat {
        ReaderPageLayout.sceneHeight(width: geo.size.width, height: geo.size.height,
                                     readPoints: readSize.points, accessibility: typeSize.isAccessibilitySize,
                                     upright: composition == .picture)
    }


    @ViewBuilder
    private func fileIllustration(in geo: GeometryProxy) -> some View {
        let height = sceneHeight(in: geo)

        PageIllustration(
            fileName: page.imageRef ?? "",
            label: page.imageLabel,
            theme: theme,
            art: page.art,
            bleeds: true,
            pixels: picturePixels,
            focusX: page.art?.picture?.focusX ?? 0.5,
            strip: composition == .picture ? page.art?.picture : nil,
            onUnavailable: artLost
        )
        .frame(height: height)
        .clipped()
    }

    @ViewBuilder
    private func spotHeader(in geo: GeometryProxy) -> some View {
        let top = topInset(geo)
        let size = ReaderPageLayout.spotHeaderSize(
            width: sides(geo).content,
            pageHeight: geo.size.height,
            contentHeight: max(0, geo.size.height - top - bottomClearance(geo)),
            accessibility: typeSize.isAccessibilitySize)
        if size.height > 0 {
            reportsArt(raised(
                PageIllustration(fileName: page.imageRef ?? "", label: page.imageLabel, theme: theme,
                                 art: page.art, bleeds: false,
                                 onUnavailable: artLost)
                    .frame(width: size.width, height: size.height)))
                .frame(maxWidth: .infinity)
                .padding(.bottom, MP.S.x6)
        }
    }

    /// Illustration and narrative share one scroll container when the reading viewport is constrained.
    private func scrollingSpot(in geo: GeometryProxy) -> some View {
        let top = topInset(geo)
        let sides = self.sides(geo)
        let width = sides.content
        let viewportHeight = max(0, geo.size.height - top - bottomClearance(geo))
        let size = ReaderPageLayout.scrollingSpotSize(width: width, pageHeight: geo.size.height)
        let narrativeHeight = ReaderPageLayout.spotNarrativeMinimumHeight(
            viewportHeight: viewportHeight, artHeight: size.height)
        return ScrollView(.vertical) {
            VStack(spacing: MP.S.x6) {
                reportsArt(raised(
                    PageIllustration(fileName: page.imageRef ?? "", label: page.imageLabel, theme: theme,
                                     art: page.art, bleeds: false,
                                     onUnavailable: artLost)
                        .frame(width: size.width, height: size.height)))
                    .frame(maxWidth: .infinity)
                narrative(available: CGSize(width: width, height: narrativeHeight))
                    .frame(maxWidth: measure, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: narrativeHeight, alignment: .center)
            }
            .padding(.leading, sides.leading)
            .padding(.trailing, sides.trailing)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .modifier(ReadingFade(active: typeSize.isAccessibilitySize))
        .padding(.top, top)
        .padding(.bottom, bottomClearance(geo))
    }

    // MARK: - Tam sayfa resim

    private var picturePixels: CGFloat? { composition == .picture ? ReaderImageLoader.picturePixels : nil }

    /// Resim baştan başa, yazı onun boş bıraktığı yerde ve ortalı (karar: 27 Aralık 2026,
    /// Batuhan). Yazı resme basılı değildir: büyür, okunur, sesle izlenir.
    @ViewBuilder
    private func picturePage(in geo: GeometryProxy) -> some View {
        if let picture = page.art?.picture {
            let area = ReaderPageLayout.pictureTextArea(picture, page: geo.size, top: topInset(geo), bottom: bottomClearance(geo))
            let wide = sizeClass == .regular
            ZStack(alignment: .top) {
                PageIllustration(fileName: page.imageRef ?? "", label: page.imageLabel, theme: theme, art: page.art,
                                 pixels: picturePixels, focusX: picture.focusX ?? 0.5, onUnavailable: artLost)
                asOneText(ViewThatFits(in: .vertical) {
                    ForEach(ReaderPageLayout.pictureTextSizes(chosen: readSize.points, wide: wide), id: \.self) { size in
                        pictureText(size: size, ink: picture.ink.paper)
                    }
                })
                .frame(maxWidth: measure * (wide ? 1.2 : 1))
                .padding(.leading, sides(geo).leading)
                .padding(.trailing, sides(geo).trailing)
                .frame(maxWidth: .infinity)
                .frame(height: area.upperBound - area.lowerBound)
                .offset(y: area.lowerBound)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func pictureText(size: CGFloat, ink: MP.ReadTheme) -> some View {
        let mark = readAlongMark
        let gap = size * spacing.factor * 0.5
        return VStack(spacing: gap + size * 0.4) {
            ForEach(Array(page.paragraphs.enumerated()), id: \.offset) { i, paragraph in
                let whole = 0..<(paragraph as NSString).length
                let read = mark.flatMap { $0.paragraph == i ? $0 : nil }
                block(readerText(ReaderWords.attributed(paragraph, words: page.words, size: size,
                                            ink: ink.body, highlight: ink.highlight, childName: childName,
                                            readAlong: read.map { .init(start: $0.start, end: $0.end,
                                                                        fill: ink.readAlong, readInk: ink.body) },
                                            openWordID: openWord.selected?.id,
                                            underline: underline(paragraph: i, range: whole)))
                    .lineSpacing(gap)
                    .tracking(ReaderText.tracking(size, easyReading: easyReading))
                    .tint(ink.highlight)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true),
                      index: i, paragraph: i, range: whole, size: size, gap: gap)
            }
        }
    }

    // MARK: - 27 · Açık kitap

    /// Geniş yatay ekranda sayfa açık kitap olur: solda resim, sağda metin,
    /// ortada sırt gölgesi. Resimsiz sayfanın solunda masalın dünya işareti
    /// durur; metin iPhone Duo'nun kat yerine binmez (30 Aralık 2026). En büyük
    /// yazı boyutlarında metin tüm genişliği alır.
    private func isSpread(_ geo: GeometryProxy) -> Bool {
        ReaderPageLayout.opensAsBook(composition, width: geo.size.width, height: geo.size.height,
                                     regular: sizeClass == .regular, accessibility: typeSize.isAccessibilitySize)
    }

    private func spread(in geo: GeometryProxy) -> some View {
        let half = geo.size.width / 2
        return HStack(spacing: 0) {
            Group {
                if hasScene { spreadArt } else { leftPage(in: geo, half: half) }
            }
                .frame(width: half, height: geo.size.height)
                .clipped()
                .accessibilityHidden(!hasScene || page.imageLabel == nil)
            GeometryReader { right in
                textColumn(in: right, portrait: nil)
                    .padding(.leading, StoryPageView.gutter + MP.S.x4)
                    .padding(.trailing, max(StoryPageView.gutter + MP.S.x4, sides(geo).trailing))
                    .padding(.top, topInset(geo))
                    .padding(.bottom, bottomClearance(geo))
            }
            .frame(width: half, height: geo.size.height)
            // Kitabın sırtı: kâğıt gölgelemesi (malzeme taklidi).
            .overlay(alignment: .leading) {
                LinearGradient(colors: [MPColor.shadowInk.opacity(0.10), MPColor.shadowInk.opacity(0)],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(width: MP.S.x8)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    /// Sahnesiz sayfanın solu: küçük resim, açılışın portresi ya da dünya işareti.
    private func leftPage(in geo: GeometryProxy, half: CGFloat) -> some View {
        let top = topInset(geo), bottom = bottomClearance(geo)
        let side = ReaderPageLayout.leftPageArtSide(half: half, room: geo.size.height - top - bottom)
        return Group {
            if composition == .spot {
                reportsArt(raised(
                    PageIllustration(fileName: page.imageRef ?? "", label: page.imageLabel, theme: theme,
                                     art: page.art, bleeds: false, onUnavailable: artLost)
                        .frame(width: side, height: side)))
            } else if let openingPortrait {
                Image(openingPortrait).resizable().scaledToFit().frame(height: side * 0.7)
            } else {
                MPIcon(symbol, size: side * 0.28, weight: .semibold).foregroundStyle(accent.opacity(0.35))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, top)
        .padding(.bottom, bottom)
    }

    /// Resimli açık kitabın sol sayfası kenardan kenara.
    @ViewBuilder
    private var spreadArt: some View {
        if let scene = page.scene {
            StorySceneView(scene: scene)
                .aspectRatio(StorySceneView.aspectRatio, contentMode: .fill)
                .pagePiece(.scene(scene), bleeds: true)
        } else if let file = page.imageRef {
            PageIllustration(fileName: file, label: page.imageLabel, theme: theme,
                             pixels: picturePixels, onUnavailable: artLost)
        }
    }

    // MARK: - Metin

    /// Metin sütunu.
    ///
    /// Kaydırılabilir olması, eski üretim hattından gelen masallar yüzünden:
    /// onların sayfaları 1500 karaktere kadar çıkabiliyor ve sabit bir sayfada
    /// alt kısmı okunamadan kesiliyordu. Yeni motor sayfaları zaten kısa
    /// kesiyor, dolayısıyla tipik masalda kaydırma hiç devreye girmez —
    /// `.basedOnSize` içerik sığdığında sekmeyi de kapatır, yani sığan sayfa
    /// sabit bir sayfa gibi davranır.
    ///
    /// Sığan metnin yeri `ReaderPageLayout.liftShare`'den gelir;
    /// uzun metin aynı sütunda baştan kaydırılabilir.
    /// Yeni kelimenin rengi: okuma temasının kahraman adı tonu (teslimde
    /// `reader.*.heroName`), üç temada da kâğıda karşı okunur.
    private var wordHighlight: Color { theme.highlight }

    /// Metin sütununun kendi yüksekliği ölçülür, sayfanınki değil. Önceden
    /// sayfanın tam yüksekliği kullanılıyordu; sütun ise üst ve alt boşluk
    /// kadar kısaydı, bu yüzden kısa metin bile her zaman biraz taşıyor ve
    /// parmakla yukarı aşağı oynuyordu (21 Ekim 2026). Sığan metin artık
    /// kıpırdamaz; kaydırma yalnızca gerçekten sığmayan eski uzun sayfalarda.
    private func textColumn(in geo: GeometryProxy) -> some View { textColumn(in: geo, portrait: openingPortrait) }

    /// `portrait`: metnin üstündeki açılış portresi; açık kitapta sol sayfadadır.
    private func textColumn(in geo: GeometryProxy, portrait: String?) -> some View {
        GeometryReader { viewport in
            textScroll(available: viewport.size, portrait: portrait,
                       scale: typeSize.isAccessibilitySize ? 1
                           : ReaderPageLayout.readingScale(column: viewport.size.width, pageHeight: geo.size.height))
        }
    }

    private func textScroll(available: CGSize, portrait: String?, scale: CGFloat) -> some View {
        ScrollView(.vertical) {
            if let portrait {
                Image(portrait).resizable().scaledToFit()
                    .frame(height: min(available.height * 0.25, 120))
                    .accessibilityHidden(true)
            }
            ReaderLift(height: portrait == nil ? max(available.height, 0) : 0,
                       share: ReaderPageLayout.liftShare(composition: composition, layout: layout)) {
                reportsText(narrative(available: available, scale: scale).frame(maxWidth: measure * scale, alignment: .leading),
                            column: available.height)
                    // Sütun ekrandan darsa (dik iPad) ortada durur.
                    .frame(maxWidth: .infinity)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .modifier(ReadingFade(active: typeSize.isAccessibilitySize))
    }

    /// Metnin başı, sonu ve altındaki boşluk; ağaçlar ve Aa paneli okur.
    private func reportsText<Content: View>(_ text: Content, column: CGFloat) -> some View {
        let number = page.index
        return text.onGeometryChange(for: PlacedPart.self) { PlacedPart(page: number, frame: $0.frame(in: .named(pageSpace))) } action: { placed in
            let frame = placed.frame
            let free = max(0, column - frame.height)
            let share = ReaderPageLayout.liftShare(composition: composition, layout: layout)
            room?.place(text: .init(top: frame.minY, bottom: frame.maxY, open: free * (1 - share)), page: placed.page)
        }
    }

    /// Basılı tutulan cümle bloğun yerinden bulunur.
    private func block<Content: View>(_ text: Content, index: Int, paragraph: Int, range: Range<Int>,
                                      size: CGFloat, gap: CGFloat) -> some View {
        let paragraphs = page.paragraphs, number = page.index
        let pitch = size * 1.364 * textScale + gap
        return text.onGeometryChange(for: PlacedPart.self) {
            PlacedPart(page: number, part: index, pitch: pitch, frame: $0.frame(in: .named(pageSpace)))
        } action: { placed in
            room?.place(block: .init(frame: placed.frame, paragraphs: paragraphs, paragraph: paragraph, range: range, pitch: pitch),
                        at: index, page: number)
        }
    }

    /// Basılı tutulan cümlenin bu bloktaki yeri.
    private func underline(paragraph: Int, range: Range<Int>) -> Range<Int>? {
        guard let held, held.page == page.index, held.paragraph == paragraph else { return nil }
        let from = max(held.start, range.lowerBound), to = min(held.end, range.upperBound)
        return from < to ? (from - range.lowerBound)..<(to - range.lowerBound) : nil
    }

    /// Anlatıcının bu sayfadaki yeri; tek cümle okunurken de sayfanın koordinatında.
    private var spokenLocation: (location: Int, length: Int)? {
        guard let value = spoken.value,
              let location = ReaderText.pageLocation(of: value.text, at: value.location, paragraphs: page.paragraphs,
                                                     held: held?.page == page.index ? held : nil) else { return nil }
        return (location, value.length)
    }

    private func narrative(available: CGSize, scale: CGFloat = 1) -> some View {
        let blocks = rhythmBlocks(available: available)
        return asOneText(Group {
            if let blocks {
                rhythmNarrative(blocks, available: available, scale: scale)
            } else {
                legacyNarrative(scale)
            }
        })
    }

    /// VoiceOver sayfayı tek parça okur; kelimeler dokununca kartını açar.
    private func asOneText<Content: View>(_ text: Content) -> some View {
        text
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(page.spokenText)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityTextContentType(.narrative)
        .modifier(WordActions(words: ReaderWords.words(in: page.paragraphs, from: page.words)))
        .environment(\.openURL, OpenURLAction { url in
            ReaderWordSelection.shared.handle(url, in: page.words)
        })
    }

    private func legacyNarrative(_ scale: CGFloat) -> some View {
        // Paragraf arası satır aralığının üstünde kalır (9 Aralık incelemesi).
        VStack(alignment: .leading, spacing: readSize.points * scale * (spacing.factor + 0.4)) {
            if !page.title.isEmpty {
                Text(page.title)
                    .font(MP.F.displaySM())
                    .mpTightTracking(21)
                    .foregroundStyle(theme.foreground)
                    .padding(.bottom, MP.S.x1)
            }
            switch layout {
            case .breath: breathLines(scale)
            case .paragraphs: paragraphs(scale)
            }
        }
    }

    private func rhythmBlocks(available: CGSize) -> [ReaderRhythmBlock]? {
        guard ReaderReadingRhythm.isEligible(composition: composition,
                                             accessibility: typeSize.isAccessibilitySize,
                                             compactHeight: verticalClass == .compact,
                                             viewport: available) else { return nil }
        return ReaderReadingRhythm.blocks(paragraphs: page.paragraphs, reading: page.reading, layout: layout)
    }

    private func rhythmNarrative(_ blocks: [ReaderRhythmBlock], available: CGSize, scale: CGFloat) -> some View {
        let hasTitle = !page.title.isEmpty
        let offset = hasTitle ? 1 : 0
        let base = readSize.points * scale
        let size = layout == .breath ? readSize.larger.points * scale : base
        // Bloklar arası boşluk, bloğun kendi satır aralığından küçük olursa
        // cümle içinde kırılan satır cümleler arasından açık duruyordu
        // (9 Aralık incelemesi). Ayrım her zaman satır aralığının üstünde.
        let lineGap = size * (layout == .breath ? max(spacing.factor, MP.ReadSpacing.rahat.factor) : spacing.factor)
        let gaps = blocks.enumerated().map { index, block in
            if index == 0 { return hasTitle ? base * 0.55 : 0 }
            if layout == .paragraphs { return lineGap + base * 0.4 }
            return block.sourceParagraph == blocks[index - 1].sourceParagraph
                ? lineGap + size * 0.2 : lineGap + size * 0.7
        }
        let quiet = Set(blocks.indices.filter { $0 > 0 && blocks[$0].quiet }.map { $0 + offset })
        return ReaderRhythmLayout(gaps: (hasTitle ? [0] : []) + gaps,
                                  quietIndices: quiet, viewportHeight: available.height,
                                  trailing: layout == .breath ? size * 0.5 : 0) {
            if hasTitle {
                Text(page.title).font(MP.F.displaySM()).mpTightTracking(21)
                    .foregroundStyle(theme.foreground).padding(.bottom, MP.S.x1)
            }
            ForEach(Array(blocks.enumerated()), id: \.offset) { index, block in
                rhythmText(block, index: index, size: size)
            }
        }
    }

    private func rhythmText(_ block: ReaderRhythmBlock, index: Int, size: CGFloat) -> some View {
        let dialogue = layout == .paragraphs && ReaderText.isDialogue(page.paragraphs[block.sourceParagraph])
        let factor = layout == .breath ? max(spacing.factor, MP.ReadSpacing.rahat.factor) : spacing.factor
        return self.block(readerText(ReaderWords.attributed(block.text, words: page.words, size: size,
                                          ink: theme.body, highlight: wordHighlight,
                                          childName: childName, readAlong: rhythmMark(block), openWordID: openWord.selected?.id,
                                          underline: underline(paragraph: block.sourceParagraph, range: block.sourceRange)))
            .lineSpacing(size * factor)
            .tracking(ReaderText.tracking(size, easyReading: easyReading))
            .tint(wordHighlight)
            .fixedSize(horizontal: false, vertical: true),
                          index: index, paragraph: block.sourceParagraph, range: block.sourceRange, size: size, gap: size * factor)
            .padding(.leading, dialogue ? MP.S.x3 : 0)
            .overlay(alignment: .leading) {
                if dialogue {
                    Capsule().fill(theme.muted.opacity(0.35)).frame(width: MP.E.width)
                        .accessibilityHidden(true)
                }
            }
    }

    private func readerText(_ text: AttributedString) -> Text {
        if marksWords, #available(iOS 18.0, *) { return PulledWord.marked(text) }
        return Text(text)
    }

    private func rhythmMark(_ block: ReaderRhythmBlock) -> ReaderWords.ReadAlong? {
        let source: ReadAlongMark?
        if layout == .breath {
            guard let value = spokenLocation,
                  let word = ReaderText.breathWordMark(paragraphs: page.paragraphs,
                                                      location: value.location, length: value.length) else { return nil }
            let sentence = ReaderText.sentenceRanges(in: page.paragraphs[word.paragraph])[word.line]
            source = .init(paragraph: word.paragraph, start: sentence.lowerBound + word.start,
                           end: sentence.lowerBound + word.end)
        } else { source = readAlongMark }
        guard let local = block.localMark(source, in: page.paragraphs) else { return nil }
        // Younger readers retain word highlighting without dimming earlier text.
        if layout == .breath, local.isEmpty { return nil }
        return .init(start: local.lowerBound, end: local.upperBound,
                     fill: theme.readAlong, readInk: layout == .breath ? theme.body : readInk)
    }

    /// 7-10 yaş: paragraflar ayrı ayrı dizilir. `lineSpacing` tek başına
    /// paragrafı satırdan ayırt edemez; diyalog da böylece balonsuz ve ikinci
    /// bir yazı stili olmadan ayrılır (§15). Sesli okurken okunan cümle
    /// fosforlu kalemle işaretlenir, öncesi söner: kelime kelime değil cümle
    /// cümle, çünkü her kelimeyi işaretlemek dikkati dağıtır.
    @ViewBuilder
    private func paragraphs(_ scale: CGFloat) -> some View {
        let size = readSize.points * scale
        let mark = readAlongMark
        ForEach(Array(page.paragraphs.enumerated()), id: \.offset) { i, paragraph in
            let whole = 0..<(paragraph as NSString).length
            block(readerText(ReaderWords.attributed(paragraph, words: page.words, size: size,
                                        ink: theme.body, highlight: wordHighlight,
                                        childName: childName,
                                        readAlong: readAlong(for: i, mark: mark, in: paragraph),
                                        openWordID: openWord.selected?.id,
                                        underline: underline(paragraph: i, range: whole)))
                .lineSpacing(size * spacing.factor)
                // Kolay okuma: harf arası açılır, font Nunito kalır.
                .tracking(ReaderText.tracking(size, easyReading: easyReading))
                .tint(wordHighlight)
                .fixedSize(horizontal: false, vertical: true),
                  index: i, paragraph: i, range: whole, size: size, gap: size * spacing.factor)
                // Konuşma paragrafı solda ince bir çizgiyle ayrılır.
                .padding(.leading, ReaderText.isDialogue(paragraph) ? MP.S.x3 : 0)
                .overlay(alignment: .leading) {
                    if ReaderText.isDialogue(paragraph) {
                        Capsule().fill(theme.muted.opacity(0.35))
                            .frame(width: MP.E.width)
                            .accessibilityHidden(true)
                    }
                }
        }
    }

    /// 3-6 yaş: her cümle kendi satırında, seçilen boyutun bir üstünde ve en
    /// az "Rahat" satır arasıyla. Sağ kenar serbest, heceleme yok. Paragraflar
    /// arasında daha geniş bir nefes.
    @ViewBuilder
    private func breathLines(_ scale: CGFloat) -> some View {
        let size = readSize.larger.points * scale
        let lineGap = size * max(spacing.factor, MP.ReadSpacing.rahat.factor)
        let word = breathWordMark
        ForEach(Array(ReaderText.breathLines(of: page.paragraphs).enumerated()), id: \.offset) { p, lines in
            // Cümleler arası, cümle içi satır aralığından biraz açık (9 Aralık).
            VStack(alignment: .leading, spacing: lineGap + size * 0.2) {
                ForEach(Array(lines.enumerated()), id: \.offset) { l, line in
                    // Sesli okumada okunan kelime fosforlu kalemle; satırın gerisi olduğu gibi.
                    let mark = word.flatMap { $0.paragraph == p && $0.line == l ? $0 : nil }
                    let ranges = ReaderText.sentenceRanges(in: page.paragraphs[p])
                    let range = ranges.indices.contains(l) ? ranges[l] : 0..<0
                    block(readerText(ReaderWords.attributed(line, words: page.words, size: size,
                                                ink: theme.body, highlight: wordHighlight,
                                                childName: childName,
                                                readAlong: mark.map { .init(start: $0.start, end: $0.end,
                                                                            fill: theme.readAlong, readInk: theme.body) },
                                                openWordID: openWord.selected?.id,
                                                underline: underline(paragraph: p, range: range)))
                        .lineSpacing(lineGap)
                        .tracking(ReaderText.tracking(size, easyReading: easyReading))
                        .tint(wordHighlight)
                        .fixedSize(horizontal: false, vertical: true),
                          index: p * 100 + l, paragraph: p, range: range, size: size, gap: lineGap)
                }
            }
            .padding(.bottom, size * 0.5)
        }
    }

    /// 3-6 yaş: anlatıcı bu sayfayı okuyorsa okunan kelime (Faz 5). Küçük okur
    /// kelimeyi sesle eşler; 7-10 yaşta cümle takibi kalır.
    private var breathWordMark: BreathWordMark? {
        guard layout == .breath, let value = spokenLocation else { return nil }
        return ReaderText.breathWordMark(paragraphs: page.paragraphs, location: value.location, length: value.length)
    }

    /// Anlatıcı bu sayfayı okuyorsa okunan cümle.
    private var readAlongMark: ReadAlongMark? {
        guard layout == .paragraphs, let value = spokenLocation else { return nil }
        return ReaderText.readAlongMark(paragraphs: page.paragraphs, spokenLocation: value.location)
    }

    /// Tek cümle dinlenirken öncesi okunmuş sayılmaz, sönmez.
    private var readInk: Color { held?.page == page.index ? theme.body : theme.muted }

    private func readAlong(for index: Int, mark: ReadAlongMark?, in paragraph: String) -> ReaderWords.ReadAlong? {
        guard let mark, index <= mark.paragraph else { return nil }
        let whole = (paragraph as NSString).length
        // Önceki paragraflar bütünüyle okunmuş; okunan paragrafta cümleye kadar.
        return index < mark.paragraph
            ? .init(start: whole, end: whole, fill: .clear, readInk: readInk)
            : .init(start: mark.start, end: mark.end, fill: theme.readAlong, readInk: readInk)
    }

    // MARK: - Künye

    @ViewBuilder
    private var folioLine: some View {
        if folio != nil {
            VStack {
                Spacer(minLength: 0)
                // Kitaptaki gibi yalnızca sayfa numarası, ortada ve sessiz.
                Text("— \(page.index + 1) —")
                    .font(MP.F.caption())
                    .foregroundStyle(theme.muted)
                    // Tam sayfa resmin üstüne numara basılmaz.
                    .opacity(showsFolio && composition != .picture ? 0.75 : 0)
                    .animation(MP.M.gated(MP.M.easeOut), value: showsFolio)
                    .padding(.bottom, MP.S.x2 + readerSafeBottom)
            }
            .accessibilityHidden(true)   // konum, sayfa etiketinde zaten var
        }
    }

    private var pageAccessibilityLabel: String {
        guard let folio else { return "Masalın sonu" }
        return "Sayfa \(folio.replacingOccurrences(of: " / ", with: ", toplam "))"
    }
}

/// En büyük yazıda sığmayan satır bıçakla kesilmez, altta solar: devamı var.
private struct ReadingFade: ViewModifier {
    let active: Bool

    func body(content: Content) -> some View {
        if active {
            content
                .contentMargins(.bottom, MP.S.x7, for: .scrollContent)
                .mask {
                    VStack(spacing: 0) {
                        Rectangle()
                        LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                            .frame(height: MP.S.x7)
                    }
                }
        } else {
            content
        }
    }
}

/// Resmin sayfadaki duruşu.
enum ReaderArtRise {
    /// Hep yerinde.
    case still
    /// Sayfa henüz çevriliyor: resim yatık, görünmez.
    case waiting
    /// Sayfa indi: resim bir kez kalkar.
    case ready
}

/// Kısa içeriği sütunda `share` oranında aşağı koyar; uzun içerik baştan başlar.
private struct ReaderLift: Layout {
    let height: CGFloat
    let share: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil)) }
        return CGSize(width: sizes.map(\.width).max() ?? 0, height: max(height, sizes.map(\.height).max() ?? 0))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for view in subviews {
            let size = view.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
            view.place(at: CGPoint(x: bounds.minX, y: bounds.minY + max(0, bounds.height - size.height) * share),
                       anchor: .topLeading, proposal: ProposedViewSize(width: bounds.width, height: size.height))
        }
    }
}

extension StoryPagePicture.Ink {
    /// Resmin üstündeki yazı ve düğmeler, aynı koyuluktaki kâğıdın renklerini alır.
    var paper: MP.ReadTheme { self == .light ? .night : .light }
}

// MARK: - Çizim yükleme

/// Sayfanın çizimi.
///
/// Yükleme asenkron; beklerken dönen bir çark değil kâğıt gösterilir. Bir
/// kitabın sayfası yüklenmez, oradadır — ve 200 ms'lik bir çark o izlenimi
/// bozacak tek şeydir.
struct PageIllustration: View {

    let fileName: String
    let label: String?
    let theme: MP.ReadTheme
    var art: StoryPageArt? = nil
    /// Kenardan kenara: kutuyu doldurur, köşesiz. iPad açık kitabın sol
    /// sayfası da böyle; telefonda dikey sayfa da artık böyle (21 Ekim 2026).
    var bleeds: Bool = true
    /// Yüklenecek uzun kenar; boşsa kutunun genişliği.
    var pixels: CGFloat? = nil
    /// Yanlar kesilince görünür kalan yer: 0 sol, 1 sağ.
    var focusX: Double = 0.5
    /// Dik resim kısa bir şeritteyse dolu yarısı görünsün.
    var strip: StoryPagePicture? = nil
    var onUnavailable: () -> Void = {}
    @Environment(\.displayScale) private var displayScale

    @State private var image: UIImage?

    var body: some View {
        GeometryReader { geo in
            Group {
                // Bellekteki çizim ilk karede hazır: sayfa el değiştirirken yanıp sönmez.
                if let image = image ?? remembered(width: target(geo)) {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: bleeds ? .fill : .fit)
                        .offset(x: bleeds ? ReaderPageLayout.pictureOffset(image: image.size, page: geo.size, focusX: focusX) : 0,
                                y: bleeds ? ReaderPageLayout.pictureLift(image: image.size, page: geo.size, picture: strip) : 0)
                        .frame(width: geo.size.width, height: geo.size.height)
                        // Çerçevesiz ve köşesiz: çizim kâğıdın bir parçası,
                        // listedeki bir küçük resim gibi kutulanmaz (§12).
                        .clipped()
                        .pagePiece(.image(image), bleeds: bleeds)
                } else {
                    Color.clear
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .task(id: "\(fileName):\(art?.assetDigest ?? "")@\(Int(target(geo)))") {
                image = nil
                guard !fileName.isEmpty || art?.isBundledSpot == true else { return }
                let width = target(geo)
                let loaded: UIImage?
                if let art, art.isBundledSpot {
                    loaded = await ReaderImageLoader.shared.image(art: art, targetPixelWidth: width)
                } else {
                    loaded = await ReaderImageLoader.shared.image(named: fileName, targetPixelWidth: width)
                }
                guard !Task.isCancelled else { return }
                if loaded == nil { onUnavailable() }
                withAnimation(MP.M.gated(MP.M.easeOut)) { image = loaded }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(label ?? "")
        .accessibilityHidden(label == nil)
    }

    private func target(_ geo: GeometryProxy) -> CGFloat { pixels ?? geo.size.width * displayScale }

    private func remembered(width: CGFloat) -> UIImage? {
        if let art, art.isBundledSpot { return ReaderImageLoader.shared.remembered(art: art, targetPixelWidth: width) }
        return fileName.isEmpty ? nil : ReaderImageLoader.shared.remembered(named: fileName, targetPixelWidth: width)
    }
}


/// Kenardan kenara çizimin alt kenarı: kâğıt, çizimin üstüne hafif bir yayla
/// biner. Çizim kutu gibi düz bir çizgiyle bitmez, sayfaya karışır.
struct PaperLip: View {
    let theme: MP.ReadTheme

    var body: some View {
        LipShape()
            .fill(theme.paper)
            .frame(height: MP.S.x5)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private struct LipShape: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - rect.height * 0.35))
            p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY - rect.height * 0.35),
                           control: CGPoint(x: rect.midX, y: rect.minY - rect.height * 0.6))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            p.closeSubpath()
            return p
        }
    }
}

/// VoiceOver: sayfa tek parça okunur; her yeni kelime bir eylem olarak
/// eklenir ("Yeni kelime: müjdelemek"), seçilince kartı açar.
private struct WordActions: ViewModifier {
    let words: [StoryWord]
    func body(content: Content) -> some View {
        words.reduce(AnyView(content)) { view, word in
            AnyView(view.accessibilityAction(named: "Yeni kelime: \(word.term)") {
                ReaderWordSelection.shared.selected = word
            })
        }
    }
}
