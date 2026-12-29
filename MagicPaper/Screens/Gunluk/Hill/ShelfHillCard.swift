import SwiftUI

/// Bir raf: adı, işareti, öne çıkan üç kitabı.
struct ShelfDoor: Identifiable, Equatable {
    /// `nil`: bütün masallar.
    let shelf: ClassicShelf?
    let count: Int
    let books: [ClassicItem]

    var id: String { shelf?.rawValue ?? "hepsi" }
    var title: String { shelf?.title ?? "Bütün masallar" }
    var subtitle: String { shelf?.subtitle ?? "Hepsi bir arada" }
    var note: String { "\(count) \(shelf == .seriler ? "seri" : "masal")" }

    /// Masallar'daki kartların dizilişi: dört geniş kart, kalanlar ikişerli. Tek kalan
    /// olmasın diye sayı tekse "Bütün masallar" geniş durur.
    static func layout(_ doors: [ShelfDoor]) -> (wide: [ShelfDoor], small: [ShelfDoor], last: ShelfDoor?) {
        let front: [ClassicShelf] = [.klasikler, .anadolu, .fabllar, .uyku]
        let wide = front.compactMap { shelf in doors.first { $0.shelf == shelf } }
        let rest = doors.filter { door in !wide.contains { $0.id == door.id } }
        guard rest.count.isMultiple(of: 2) else {
            return (wide, rest.filter { $0.shelf != nil }, rest.first { $0.shelf == nil })
        }
        return (wide, rest, nil)
    }
}

extension ClassicsLibrary {
    /// Boş olmayan raflar, sonda "Bütün masallar". Original rafı sayfada kendi sırasında durur.
    var doors: [ShelfDoor] {
        let shelves: [ClassicShelf?] = [.klasikler, .anadolu, .fabllar, .uyku, .seriler, .besDakika, .hayvanlar, .sesli, nil]
        return shelves.compactMap { shelf -> ShelfDoor? in
            let items = self.items(in: shelf)
            let count = items.count + (shelf == .uyku ? originals(in: .uyku).count : 0)
            guard count > 0 else { return nil }
            // Çizimi bekleyen kapak kartta görünmez, yeterince çizilmiş varsa.
            let drawn = items.filter { !catalog.file.pendingCovers.contains($0.cover) }
            let books = drawn.count >= 3 ? drawn : drawn + items.filter { !drawn.contains($0) }
            return ShelfDoor(shelf: shelf, count: count, books: Array(books.prefix(3)))
        }
    }
}

/// Bütün raf kartları.
struct ShelfHillCards: View {
    let doors: [ShelfDoor]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = ShelfDoor.layout(doors)
        VStack(spacing: MPSpacing.lg) {
            if typeSize.isAccessibilitySize {
                // Büyük yazıda yarım kart adını sığdıramaz: hepsi alt alta.
                ForEach(doors) { ShelfHillCard(door: $0, isWide: true) }
            } else {
                ForEach(layout.wide) { ShelfHillCard(door: $0, isWide: true) }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: MPSpacing.lg), GridItem(.flexible())], spacing: MPSpacing.lg) {
                    ForEach(layout.small) { ShelfHillCard(door: $0, isWide: false) }
                }
                if let last = layout.last { ShelfHillCard(door: last, isWide: true) }
            }
        }
        .padding(.bottom, MP.E.widthLG)
    }
}

/// Rafın küçük tepesi: solda işareti, yanında üç kitabı. Karta dokununca işaret kendi
/// hareketini yapar ve raf açılır; kitaba dokununca o masal. VoiceOver kartı tek düğme okur,
/// kitaplar rafın içinde.
struct ShelfHillCard: View {
    let door: ShelfDoor
    let isWide: Bool

    @EnvironmentObject private var app: MPAppState
    @Environment(\.pageInk) private var ink
    @State private var taps = 0
    @State private var opening = false

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 0) {
                ShelfHillPicture(door: door, isWide: isWide, isNight: ink.isNight, taps: taps)
                words
                    .padding(.horizontal, MPSpacing.md)
                    .padding(.bottom, MPSpacing.md)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(ink.card)
            .clipShape(RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous))
            .mpKidSurface(ink.card, edge: ink.cardEdge, radius: MPRadius.card)
        }
        .buttonStyle(MPPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(door.title), \(door.note)")
        .accessibilityHint(door.subtitle)
        // Kartın ortasında kitaplar var; etkinleştirme adına dokunur.
        .accessibilityActivationPoint(UnitPoint(x: 0.14, y: 0.9))
        .overlay(alignment: .top) {
            if isWide { ShelfHillBooks(door: door) }
        }
        .onAppear { opening = false }
    }

    @ViewBuilder
    private var words: some View {
        VStack(alignment: .leading, spacing: MPSpacing.xxs) {
            if isWide {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: MPSpacing.sm) {
                        name
                        Spacer(minLength: MPSpacing.sm)
                        count
                    }
                    VStack(alignment: .leading, spacing: MPSpacing.xxs) { name; count }
                }
                Text(door.subtitle).mpText(.supporting).foregroundStyle(ink.muted)
                    .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            } else {
                name
                count
            }
        }
    }

    private var name: some View {
        Text(door.title).mpText(.cardTitle).foregroundStyle(ink.title)
            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
    }

    private var count: some View {
        Text(door.note).mpText(.footnote).fontWeight(.bold).foregroundStyle(ink.action)
    }

    /// İşaret önce kıpırdar, raf ardından açılır.
    private func open() {
        guard !opening else { return }
        opening = true
        MPHaptics.tap()
        if !ink.isNight { MPSound.play(.twinkle) }
        taps += 1
        Task { @MainActor in
            if !MP.M.reduceMotion { try? await Task.sleep(for: .seconds(MP.M.ShelfBeat.wait)) }
            app.router.masallarPath.append(.shelf(door.shelf))
            opening = false
        }
    }
}

/// Kartın tepesinin ölçüleri. Geniş kart 246, dar kart 117 birim.
struct ShelfHillGeometry {
    let width: CGFloat
    let isWide: Bool

    var units: CGFloat { isWide ? 246 : 117 }
    var unit: CGFloat { width / units }
    /// Tepenin doruğu ve yarıçapı, birim.
    private var crest: CGFloat { isWide ? 92 : 74 }
    private var bend: CGFloat { isWide ? 340 : 150 }
    static func ratio(isWide: Bool) -> CGFloat { isWide ? 246 / 118 : 117 / 90 }

    var radius: CGFloat { bend * unit }
    var top: CGFloat { crest * unit }

    /// Tepenin `x`'teki yüzeyi.
    func foot(_ x: CGFloat) -> CGPoint {
        let away = x - units / 2
        return CGPoint(x: x * unit, y: (crest + bend - (bend * bend - away * away).squareRoot()) * unit)
    }

    func slope(_ x: CGFloat) -> Double { Double((x - units / 2) / bend) }
    static let books: [CGFloat] = [118, 162, 206]
    static let bookWidth: CGFloat = 39
}

/// Göğü, tepesi ve işareti; süs.
private struct ShelfHillPicture: View {
    let door: ShelfDoor
    let isWide: Bool
    let isNight: Bool
    let taps: Int
    @Environment(\.pageInk) private var ink

    var body: some View {
        let mark = ShelfMark(door.shelf)
        Color.clear
            .aspectRatio(ShelfHillGeometry.ratio(isWide: isWide), contentMode: .fit)
            .overlay {
                GeometryReader { geo in
                    let hill = ShelfHillGeometry(width: geo.size.width, isWide: isWide)
                    let u = hill.unit, x: CGFloat = isWide ? 51 : hill.units / 2, size: CGFloat = isWide ? 0.76 : 0.66
                    let foot = hill.foot(x)
                    ZStack(alignment: .topLeading) {
                        Canvas { context, size in
                            context.fill(Path(CGRect(origin: .zero, size: size)),
                                         with: .color(isNight ? MP.C.Meadow.sky[HomeScenePhase.gece.index] : mark.sky))
                            if isNight {
                                for i in 0..<8 {
                                    context.star(CGFloat((i * 47 + 14) % Int(hill.units)) * u, CGFloat(8 + (i * 23) % 44) * u,
                                                 (1.8 + CGFloat(i % 3)) * u, i.isMultiple(of: 3) ? MP.C.introStar : MP.C.Room.white)
                                }
                            } else {
                                RoomArt.cloud(context.placed(size.width * 0.86, 22 * u, scaleX: 0.36 * u))
                            }
                            context.dot(size.width / 2, hill.top + hill.radius, hill.radius, ink.card)
                        }
                        ShelfMarkView(mark: mark, unit: size * u, isNight: isNight, taps: taps)
                            .rotationEffect(.radians(hill.slope(x)), anchor: .bottom)
                            .standing(at: CGPoint(x: foot.x, y: foot.y + (2 + ShelfMarkView.footRoom * size) * u))
                    }
                }
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

/// Geniş kartın üstündeki üç kitap; her biri kendi masalına uçar.
private struct ShelfHillBooks: View {
    let door: ShelfDoor

    var body: some View {
        Color.clear
            .aspectRatio(ShelfHillGeometry.ratio(isWide: true), contentMode: .fit)
            .allowsHitTesting(false)
            .overlay {
                GeometryReader { geo in
                    let hill = ShelfHillGeometry(width: geo.size.width, isWide: true)
                    ForEach(Array(zip(door.books, ShelfHillGeometry.books)), id: \.0.id) { item, x in
                        ShelfHillBook(item: item, x: x, hill: hill)
                    }
                }
            }
            .accessibilityHidden(true)
    }
}

private struct ShelfHillBook: View {
    let item: ClassicItem
    let x: CGFloat
    let hill: ShelfHillGeometry

    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var flights: BookFlights
    @Environment(\.pageInk) private var ink
    @State private var box = FrameBox()

    var body: some View {
        let u = hill.unit, foot = hill.foot(x)
        ZStack(alignment: .topLeading) {
            GroundShadow(width: 42 * u).position(x: foot.x + 2 * u, y: foot.y + 2 * u)
                .allowsHitTesting(false)
            Button { flights.open(item, from: box.frame, isNight: ink.isNight, router: app.router) } label: {
                HomeBook(art: .image(item.cover, focus: item.coverFocus), width: ShelfHillGeometry.bookWidth * u)
                    .contentShape(Rectangle())
                    .mpFrame(in: box)
            }
            .buttonStyle(MPPressStyle())
            .rotationEffect(.radians(hill.slope(x) * 1.1), anchor: .bottom)
            .standing(at: CGPoint(x: foot.x, y: foot.y + 3 * u))
        }
    }
}
