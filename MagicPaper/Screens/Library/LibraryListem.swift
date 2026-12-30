import SwiftUI

/// Listem'deki bir kitap: çocuğun kendi masalı, bir masal, bir seri ya da günlük akışın masalı.
struct ListemBook: Identifiable, Equatable {
    enum Kind { case story, tale, series, daily }

    let id: UUID
    let kind: Kind
    let title: String
    let art: MPBookCover.Art

    /// Kalbe basılanlar, en son eklenen önde. Silinmiş ya da başka çocuğa ait masal görünmez.
    @MainActor
    static func build(saved: [MPFavorites.Saved], stories: [Story], library: ClassicsLibrary,
                      art: (Story) -> MPBookCover.Art = LibraryShelfModel.coverArt) -> [ListemBook] {
        let own = Dictionary(stories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        func book(_ id: UUID) -> ListemBook? {
            if let story = own[id] {
                return ListemBook(id: id, kind: .story, title: story.title, art: art(story))
            }
            if let item = library.item(id) {
                let kind: Kind = if case .series = item { .series } else { .tale }
                return ListemBook(id: id, kind: kind, title: item.title, art: .image(item.cover, focus: item.coverFocus))
            }
            guard let daily = library.original(id) else { return nil }
            return ListemBook(id: id, kind: .daily, title: daily.story.title,
                              art: .image(daily.cover.cover, focus: daily.cover.coverFocus))
        }
        // Kararlı sıra: tarihi olmayan eski kayıtlar sonda, kendi aralarında yer değiştirmez.
        return saved
            .sorted { ($0.addedAt ?? .distantPast, $0.id.uuidString) > ($1.addedAt ?? .distantPast, $1.id.uuidString) }
            .compactMap { book($0.id) }
    }
}

/// Kalbin sözleri: masal sayfasında, seride, okuyucuda ve kitaplıkta aynı.
enum ListemWords {
    static func action(_ saved: Bool) -> String { saved ? "Listemden çıkar" : "Listeme ekle" }
    static func toast(_ saved: Bool) -> String { saved ? "Listene eklendi, Kitaplık'ta" : "Listenden çıkarıldı" }
}

/// Kitaplık'taki Listem: kapaklar yana kayar. Dokununca kitap açılır, basılı tutunca listeden çıkar.
struct ListemRow: View {
    let books: [ListemBook]
    let pageWidth: CGFloat
    /// Okuyucunun büyüyeceği kapak tepede duruyorsa buradaki yakınlaşmaz.
    let zoomsElsewhere: UUID?
    let open: (ListemBook) -> Void
    let remove: (ListemBook) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.mpReaderZoom) private var zoom

    private static let width: CGFloat = 112

    var body: some View {
        // Büyük yazıda kapak genişler: adın kelimeleri bölünmez.
        let card = PageWidth.rowCover(Self.width, page: pageWidth, largeText: typeSize.isAccessibilitySize)
        GunlukSection(title: "Listem") {
            GunlukRow {
                ForEach(books) { book in
                    Button { open(book) } label: { cover(book, card) }
                        .buttonStyle(MPPressStyle())
                        .contextMenu {
                            Button { remove(book) } label: {
                                Label(ListemWords.action(true), systemImage: "heart.slash")
                            }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(book.title)
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction(named: Text(ListemWords.action(true))) { remove(book) }
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                }
            }
            .accessibilityIdentifier("library.listem")
        }
    }

    private func cover(_ book: ListemBook, _ width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: MPSpacing.sm) {
            MPBookCover(art: book.art, width: width)
                .mpZoomSource(book.id.uuidString, in: book.id == zoomsElsewhere ? nil : zoom)
            // Başlık kapağında ad zaten kapakta yazar.
            if !book.art.showsTitle || typeSize.isAccessibilitySize {
                Text(book.title).mpText(.supporting).foregroundStyle(HomeInk.day.title)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(width: width, alignment: .leading)
        .contentShape(Rectangle())
    }
}
