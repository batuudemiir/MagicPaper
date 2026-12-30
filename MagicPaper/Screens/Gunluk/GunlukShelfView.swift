import SwiftUI

/// Raf sayfası (karar: 30 Aralık 2026, Batuhan: "make simple"): rafın adı ve iki sütun kapak.
/// Dokunulan kitap açılan sayfaya uçar.
struct GunlukShelfView: View {
    /// `nil`: bütün masallar.
    let shelf: ClassicShelf?
    @Binding var path: [GunlukRoute]

    @ObservedObject private var library = ClassicsLibrary.shared

    var body: some View {
        let items = library.items(in: shelf)
        // Günlük akışın çizimi bekleyen uyku masalları sonda.
        let originals = shelf == .uyku ? library.originals(in: .uyku) : []
        KidPlainPage(title: shelf?.title ?? "Bütün masallar", bottomPadding: GunlukLayout.bottomClearance,
                     column: PageWidth.shelfColumn) {
            if !path.isEmpty { path.removeLast() }
        } content: {
            if items.isEmpty, originals.isEmpty {
                HillWords(title: "Bu rafta henüz masal yok", note: "Yeni masallar yolda.")
            } else {
                BookGrid(items: items, originals: originals)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

/// Telefonda iki sütun kapak, en büyük yazılarda tek; geniş ekranda çoğalır (`PageWidth.bookColumns`).
/// Raf ve arama aynısını kullanır.
struct BookGrid: View {
    let items: [ClassicItem]
    var originals: [ClassicsLibrary.Original] = []

    @EnvironmentObject private var app: MPAppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var width: CGFloat = 0

    private static let gap: CGFloat = 14

    var body: some View {
        let columns = PageWidth.bookColumns(content: width, largeText: typeSize.isAccessibilitySize)
        let card = columns == 1 ? max(width * 0.8, 96).rounded(.down) : max(((width - Self.gap * CGFloat(columns - 1)) / CGFloat(columns)).rounded(.down), 96)
        let height = (card * 4 / 3).rounded()
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Self.gap, alignment: .topLeading), count: columns),
                  alignment: .leading, spacing: MPSpacing.xl) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                ShelfBookCard(item: item, width: card, height: height, showsMeta: false)
                    .mpArrival(index, once: "gunlukShelf")
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.8).combined(with: .opacity))
            }
            ForEach(originals) { original in
                ClassicShelfCard(title: original.story.title, meta: original.meta, cover: original.cover.cover,
                                 focus: original.cover.coverFocus, width: card, height: height, showsMeta: false) {
                    app.readOriginal(original.story)
                }
            }
        }
        .padding(.bottom, MP.E.widthLG)
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}
