import SwiftUI

/// Kitaplık'ın tepesi (karar: 26 Aralık 2026, Batuhan): Ragi kitabını okur, yarım kalan
/// kitap yanında bekler; ayracı kaldığın yeri gösterir. Kitaba dokununca okuyucu ondan
/// büyür. Kitaplık boşken yanında küçük bir raf durur.
struct LibraryHillScene<QuickActions: View>: View {
    /// Tepedeki kitap: yarım kalan, yoksa en son okunan; boş kitaplıkta `nil`.
    let book: LibraryItem?
    let stage: RoomStage
    /// Aynı kitap aşağıdaki duvarda da varsa okuyucu oradan büyür.
    let isZoomSource: Bool
    /// İlk kitap yerine konunca Ragi sıçrar.
    let cheers: Int
    let onOpen: (LibraryItem) -> Void
    /// Basılı tutunca açılan menü; yarım kitap duvarda durmadığı için burada da var.
    @ViewBuilder let menu: (LibraryItem) -> QuickActions

    @EnvironmentObject private var app: MPAppState
    @Environment(\.mpReaderZoom) private var zoom
    /// Okuyucu kapanınca kitap yerine konur.
    @State private var returns = 0

    var body: some View {
        let u = stage.unit
        let ragi = stage.at(88), side = stage.at(192)
        ZStack(alignment: .topLeading) {
            HillScenery(stage: stage, trees: [.init(x: 10, scale: 0.72, leaf: 1), .init(x: 273, scale: 0.8)])
            GroundShadow(width: 72 * u).position(x: ragi.x, y: ragi.y + 4 * u)
            MascotTouch(mascot: .reading, width: 92 * u * 1.06)
                .mpPose(on: cheers, seconds: MP.M.FirstBookBeat.total, anchor: .bottom) { t in
                    MPMoment.leap(at: t - MP.M.FirstBookBeat.ragi)
                }
                .sceneArrival(0.12)
                .standing(at: CGPoint(x: ragi.x, y: ragi.y + 6 * u))
                .accessibilityHidden(true)
            if let book {
                GroundShadow(width: 80 * u).position(x: side.x + 3 * u, y: side.y + 4 * u)
                Button {
                    app.readerZoomID = book.id
                    MPHaptics.tap()
                    onOpen(book)
                } label: {
                    HomeBook(art: book.art, width: 70 * u, ribbon: book.isPartlyRead)
                        // Kapaktaki ad çizimin parçası; tam boyu sahnenin altında yazar.
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                        .mpZoomSource(book.id.uuidString, in: isZoomSource ? zoom : nil)
                        .mpPose(on: returns, seconds: MP.M.HopBeat.total, anchor: .bottom, pose: MPMoment.hop(at:))
                        .contentShape(Rectangle())
                }
                .buttonStyle(MPPressStyle())
                .contextMenu { menu(book) }
                .rotationEffect(.radians(0.04), anchor: .bottom)
                .accessibilityLabel(book.title)
                .accessibilityHint(book.isPartlyRead ? "Kaldığın yerden devam eder" : "Kitabı açar")
                .sceneArrival(0.25)
                .standing(at: CGPoint(x: side.x, y: side.y + 5 * u))
            } else {
                ShelfDrawing()
                    .frame(width: 76 * u, height: 52 * u)
                    .sceneArrival(0.3)
                    .standing(at: CGPoint(x: side.x, y: side.y + 5 * u))
                    .accessibilityHidden(true)
            }
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .onChange(of: app.bookmark) { _, mark in if mark?.storyID == book?.id { returns += 1 } }
    }
}

/// Boş raf: iki tahta, kesikli bir kitap yeri.
private struct ShelfDrawing: View {
    var body: some View {
        Canvas { context, size in
            let c = context.placed(size.width / 2, size.height * 49 / 52, scaleX: size.width / 76)
            let p = MP.C.Pages.self
            let wood = p.wood
            c.oval(0, 1, 36, 3, MP.C.World.ground)
            c.box(-30, -40, 5, 36, 2, wood)
            c.box(27, -40, 5, 36, 2, wood)
            c.box(-34, -8, 72, 9, 4, wood)
            c.box(-34, -46, 72, 8, 4, wood)
            c.stroke(Path(roundedRect: CGRect(x: -18, y: -37, width: 20, height: 28), cornerRadius: 3),
                     with: .color(p.wood), style: StrokeStyle(lineWidth: 1.8, dash: [4, 4]))
        }
    }
}
