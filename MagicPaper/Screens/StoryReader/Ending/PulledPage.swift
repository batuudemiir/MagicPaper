import SwiftUI

// Son sayfanın kitaba çekilişi. Hesap `PagePull`'da, burada yalnızca çizilir: kâğıt ve
// kenardan kenara çizim kumaş gibi, kelimeler ve kâğıtsız çizim tek tek.

// MARK: - Sayfanın parçaları

/// Sayfadaki bir çizim: ne olduğu ve durduğu yer.
struct PagePiece {
    enum Art {
        case image(UIImage)
        case scene(ResolvedScene)
    }

    let art: Art
    let bounds: Anchor<CGRect>
    /// Kenardan kenara: kâğıtla birlikte bükülür. Değilse kâğıttan kopar.
    let bleeds: Bool
}

struct PagePiecesKey: PreferenceKey {
    static var defaultValue: [PagePiece] { [] }
    static func reduce(value: inout [PagePiece], nextValue: () -> [PagePiece]) { value += nextValue() }
}

private struct MarksPageWordsKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// Sayfanın metni kelime kelime işaretlenir (`PulledWord`); dizgi değişmez.
    var marksPageWords: Bool {
        get { self[MarksPageWordsKey.self] }
        set { self[MarksPageWordsKey.self] = newValue }
    }
}

extension View {
    func pagePiece(_ art: PagePiece.Art, bleeds: Bool) -> some View {
        anchorPreference(key: PagePiecesKey.self, value: .bounds) { [PagePiece(art: art, bounds: $0, bleeds: bleeds)] }
    }
}

/// Metnin kaçıncı kelimesi: uçarken kelimenin harfleri birlikte kalsın diye.
@available(iOS 18.0, *)
struct PulledWord: TextAttribute {
    let index: Int

    static func marked(_ text: AttributedString) -> Text {
        var out = Text(verbatim: "")
        var start = text.startIndex, index = 0
        while start < text.endIndex {
            var end = start
            while end < text.endIndex, !text.characters[end].isWhitespace { end = text.characters.index(after: end) }
            // Boşluk kelimeyle gider: satır kırılması aynı yerde kalır.
            while end < text.endIndex, text.characters[end].isWhitespace { end = text.characters.index(after: end) }
            out = out + Text(AttributedString(text[start..<end])).customAttribute(PulledWord(index: index))
            start = end
            index += 1
        }
        return out
    }
}

// MARK: - Çekilen sayfa

/// Okuyucunun son sayfası. `start` gelene kadar olduğu gibi durur; sonra kitap içine çeker.
struct PulledPage<Page: View>: View {
    /// Çekilmenin başladığı an; `nil` sayfa duruyor.
    let start: Date?
    let seconds: Double
    let paper: Color
    let theme: MP.ReadTheme
    /// Kitabın ağzı, sayfanın kendi koordinatında.
    let mouth: CGPoint
    let unit: CGFloat
    let calm: Bool
    @ViewBuilder let page: Page

    private var moving: Bool { start != nil }

    private var pageOpacity: Double {
        guard moving else { return 1 }
        return 0
    }

    var body: some View {
        page
            .environment(\.marksPageWords, true)
            .opacity(pageOpacity)
            // iOS 17'de kelimeler ayrı ayrı uçmaz: metin kumaşın üstünde solar.
            .animation(Self.wordsFly ? nil : MP.M.base, value: moving)
            .backgroundPreferenceValue(PagePiecesKey.self) { pieces in
                GeometryReader { geo in
                    clock { p, t in
                        PulledCloth(p: p, t: t, pieces: pieces.filter(\.bleeds).map { ($0.art, geo[$0.bounds]) },
                                    paper: paper, theme: theme, mouth: mouth, calm: calm)
                    }
                }
            }
            .overlayPreferenceValue(PagePiecesKey.self) { pieces in
                GeometryReader { geo in
                    if moving {
                        clock { p, _ in
                            ZStack {
                                ForEach(Array(pieces.filter { !$0.bleeds }.enumerated()), id: \.offset) { _, piece in
                                    leapingArt(piece.art, from: geo[piece.bounds], p: p)
                                }
                            }
                            .frame(width: geo.size.width, height: geo.size.height)
                            // Kitabın ağzının altı görünmez.
                            .mask(alignment: .top) { Rectangle().frame(height: max(0, mouth.y + 2 * unit)) }
                        }
                    }
                }
            }
            .modifier(FlyingWords(moving: moving, clock: { date in progress(date) }, mouth: mouth, unit: unit, calm: calm))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private static var wordsFly: Bool {
        if #available(iOS 18.0, *) { return true }
        return false
    }

    private func progress(_ date: Date) -> Double {
        guard let start else { return 0 }
        return min(max(date.timeIntervalSince(start) / seconds, 0), 1)
    }

    private func clock<Drawing: View>(@ViewBuilder _ drawing: @escaping (Double, Double) -> Drawing) -> some View {
        TimelineView(.animation(paused: !moving)) { timeline in
            drawing(progress(timeline.date), start.map { timeline.date.timeIntervalSince($0) } ?? 0)
        }
    }

    @ViewBuilder
    private func leapingArt(_ art: PagePiece.Art, from box: CGRect, p: Double) -> some View {
        let f = PagePull.art(at: p, from: CGPoint(x: box.midX, y: box.midY), mouth: mouth, unit: Double(unit), calm: calm)
        let trail = !calm && f.spin > 0.05 && p < 0.88
        ZStack {
            if trail { sparkles(from: box, p: p) }
            pieceView(art, size: box.size)
                .scaleEffect(x: f.scale * (2 - f.stretch), y: f.scale * f.stretch, anchor: p < 0.14 ? .bottom : .center)
                .rotationEffect(.radians(f.spin))
                .position(f.spot)
        }
    }

    /// Dalan resmin arkasında kalan birkaç kıvılcım.
    private func sparkles(from box: CGRect, p: Double) -> some View {
        ForEach(1..<4, id: \.self) { g in
            let f = PagePull.art(at: p - Double(g) * 0.045, from: CGPoint(x: box.midX, y: box.midY), mouth: mouth, unit: Double(unit), calm: false)
            let side = (g % 2 == 1 ? 22.0 : -22) * Double(unit) * (1 - p)
            IntroSparkle()
                .fill(g % 2 == 1 ? MP.C.introStar : MP.C.introPaper)
                .frame(width: CGFloat(22 - g * 4) * unit, height: CGFloat(22 - g * 4) * unit)
                .rotationEffect(.radians(p * 6))
                .position(x: f.spot.x + side, y: f.spot.y)
        }
    }
}

@ViewBuilder
private func pieceView(_ art: PagePiece.Art, size: CGSize, bleeds: Bool = false) -> some View {
    switch art {
    case .image(let image):
        Image(uiImage: image).resizable()
            .aspectRatio(contentMode: bleeds ? .fill : .fit)
            .frame(width: size.width, height: size.height)
            .clipped()
    case .scene(let scene):
        StorySceneView(scene: scene).frame(width: size.width, height: size.height)
    }
}

/// Kâğıt ve ona boyalı çizimler: satır satır bükülen kumaş.
private struct PulledCloth: View {
    let p: Double
    let t: Double
    let pieces: [(art: PagePiece.Art, box: CGRect)]
    let paper: Color
    let theme: MP.ReadTheme
    let mouth: CGPoint
    let calm: Bool

    var body: some View {
        Canvas { context, size in
            guard p < 1 else { return }
            let rows = PagePull.cloth(at: p, time: t, size: size, mouth: mouth, calm: calm)
            guard let first = rows.first else { return }
            var outline = Path()
            outline.move(to: CGPoint(x: first.left, y: first.y))
            for row in rows { outline.addLine(to: CGPoint(x: row.right, y: row.y)) }
            for row in rows.reversed() { outline.addLine(to: CGPoint(x: row.left, y: row.y)) }
            outline.closeSubpath()
            context.fill(outline, with: .color(paper))
            // Gece kâğıdı çekilirken gökten ayrılsın diye biraz aydınlanır.
            if calm, theme.isDark {
                context.fill(outline, with: .color(MP.C.World.hillNight.opacity(0.7 * EndingMotion.seg(p, 0.05, 0.35))))
            }
            guard p > 0 else { return }
            context.clip(to: outline)
            for (i, piece) in pieces.enumerated() {
                guard let symbol = context.resolveSymbol(id: i) else { continue }
                draw(symbol, in: piece.box, rows: rows, size: size, context: context)
            }
            for fold in PagePull.folds {
                var line = Path()
                line.addLines(rows.map { row in
                    let half = (row.right - row.left) / 2
                    return CGPoint(x: row.left + half + half * CGFloat(fold.at), y: row.y)
                })
                let edge = abs(fold.at) > 0.9
                let width = EndingMotion.mix(edge ? 9 : 12, 3, EndingMotion.seg(p, 0.3, 0.4))
                context.stroke(line, with: .color((theme.isDark ? MP.C.introNight : MP.C.introPurple).opacity(fold.ink * min(1, p * 4))),
                               style: StrokeStyle(lineWidth: width * size.width / 282, lineCap: .round, lineJoin: .round))
            }
        } symbols: {
            ForEach(Array(pieces.enumerated()), id: \.offset) { i, piece in
                pieceView(piece.art, size: piece.box.size, bleeds: true)
                    .overlay(alignment: .bottom) { PaperLip(theme: theme) }
                    .tag(i)
            }
        }
    }

    /// Çizimi kumaşın her satır aralığına kendi genişliğinde yatırır.
    private func draw(_ symbol: GraphicsContext.ResolvedSymbol, in box: CGRect, rows: [PagePull.Row],
                      size: CGSize, context: GraphicsContext) {
        guard size.width > 0 else { return }
        for (a, b) in zip(rows, rows.dropFirst()) {
            guard b.source > box.minY, a.source < box.maxY, b.source > a.source else { continue }
            let tall = (b.y - a.y) / (b.source - a.source)
            let left = (a.left + b.left) / 2, wide = ((a.right + b.right) / 2 - left) / size.width
            guard tall > 0.002, wide > 0.002 else { continue }
            var band = context
            band.translateBy(x: left, y: a.y)
            band.scaleBy(x: wide, y: tall)
            // Bir nokta bindirme: satırların arasında ince çizgi kalmasın.
            band.clip(to: Path(CGRect(x: 0, y: 0, width: size.width, height: b.source - a.source + 1 / tall)))
            band.draw(symbol, in: CGRect(x: box.minX, y: box.minY - a.source, width: box.width, height: box.height))
        }
    }
}

// MARK: - Uçan kelimeler

/// iOS 18'den beri her kelime kendi yayıyla kitabın ağzına uçar.
private struct FlyingWords: ViewModifier {
    let moving: Bool
    let clock: (Date) -> Double
    let mouth: CGPoint
    let unit: CGFloat
    let calm: Bool

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.overlayPreferenceValue(Text.LayoutKey.self) { layouts in
                GeometryReader { geo in
                    if moving {
                        let words = Self.words(in: layouts, geo)
                        TimelineView(.animation) { timeline in
                            let p = clock(timeline.date)
                            Canvas { context, _ in
                                for (i, word) in words.enumerated() { draw(word, i, of: words.count, at: p, in: context) }
                            }
                        }
                    }
                }
            }
        } else {
            content
        }
    }

    @available(iOS 18.0, *)
    private struct Word {
        var runs: [(run: Text.Layout.Run, origin: CGPoint)]
        var box: CGRect
    }

    @available(iOS 18.0, *)
    private static func words(in layouts: Text.LayoutKey.Value, _ geo: GeometryProxy) -> [Word] {
        var words: [Word] = []
        for item in layouts {
            let origin = geo[item.origin]
            for line in item.layout {
                var last: Int?
                for run in line {
                    let box = run.typographicBounds.rect.offsetBy(dx: origin.x, dy: origin.y)
                    let index = run[PulledWord.self]?.index
                    if let index, index == last, !words.isEmpty {
                        words[words.count - 1].runs.append((run, origin))
                        words[words.count - 1].box = words[words.count - 1].box.union(box)
                    } else {
                        words.append(Word(runs: [(run, origin)], box: box))
                    }
                    last = index
                }
            }
        }
        return words
    }

    @available(iOS 18.0, *)
    private func draw(_ word: Word, _ i: Int, of count: Int, at p: Double, in context: GraphicsContext) {
        let from = CGPoint(x: word.box.midX, y: word.box.midY)
        let f = PagePull.word(i, of: count, at: p, from: from, mouth: mouth, unit: Double(unit), calm: calm)
        guard f.opacity > 0 else { return }
        var c = context
        c.opacity = f.opacity
        c.translateBy(x: f.spot.x, y: f.spot.y)
        c.rotate(by: .radians(f.spin))
        c.scaleBy(x: f.scale, y: f.scale)
        for (run, origin) in word.runs {
            var glyphs = c
            glyphs.translateBy(x: origin.x - from.x, y: origin.y - from.y)
            glyphs.draw(run)
        }
    }
}
