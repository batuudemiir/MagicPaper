import SwiftUI

/// "Çıkartma albümüm"ün tepesi (karar: 26 Aralık 2026, Batuhan): açık albüm son sekiz
/// çıkartmayı gösterir. Yeni gelen yukarıdan iner, yerine yapışır; albüm ezilir.
/// Dokununca çıkartma zıplar, masalının adını söyler. Aynı çıkartmalar sahnenin
/// altındaki aylarda düğme olarak durur; sahne VoiceOver'a gizlidir.
struct StickerAlbumScene: View {
    /// En yeni başta.
    let stickers: [MPSticker]
    let stage: RoomStage
    let isNight: Bool
    /// Bu açılışta yapışan çıkartma.
    let freshID: String?
    let sticks: Int
    let landings: Int

    @State private var talk: SceneTalk?
    @State private var hops: [String: Int] = [:]

    private static let columns: [CGFloat] = [-80, -28, 28, 80]
    private static let tilts = [-0.06, 0.04, -0.03, 0.07, 0.05, -0.05, 0.06, -0.04]
    static let slots = 8

    /// Sayfadaki sıra: en yeni en sonda.
    static func page(_ stickers: [MPSticker]) -> [MPSticker] { Array(stickers.prefix(slots).reversed()) }

    var body: some View {
        let page = Self.page(stickers)
        ZStack(alignment: .topLeading) {
            HillScenery(stage: stage, isNight: isNight,
                        trees: [.init(x: 14, scale: 0.8, leaf: 1), .init(x: 268, scale: 0.9)])
            AlbumDrawing(empty: emptySlots(page))
                .frame(width: 232 * stage.unit, height: 132 * stage.unit)
                .mpPose(on: landings, seconds: MP.M.cardSettle, anchor: .bottom, pose: MPMoment.settle(at:))
                .sceneArrival(0.1)
                .standing(at: CGPoint(x: stage.middle, y: stage.crest + 13 * stage.unit))
            ForEach(Array(page.enumerated()), id: \.element.id) { index, sticker in
                slot(sticker, index)
            }
            if landings > 0, !isNight, let last = page.indices.last {
                PaperBurst().position(point(last))
            }
            SceneBalloonLayer(talk: $talk, stage: stage)
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .accessibilityHidden(true)
    }

    /// Yapışmamış yeni çıkartmanın yeri de kesikli görünür.
    private func emptySlots(_ page: [MPSticker]) -> Set<Int> {
        var empty = Set(page.count..<Self.slots)
        if freshID != nil, landings == 0, let last = page.indices.last { empty.insert(last) }
        return empty
    }

    private func point(_ index: Int) -> CGPoint {
        CGPoint(x: stage.middle + Self.columns[index % 4] * stage.unit,
                y: stage.crest + (9 - 93 + CGFloat(index / 4) * 52) * stage.unit)
    }

    private func slot(_ sticker: MPSticker, _ index: Int) -> some View {
        let p = point(index)
        let art = PageSticker(sticker: sticker, width: 36 * stage.unit)
        return Button {
            MPHaptics.tap()
            if !isNight { MPSound.play(.twinkle) }
            hops[sticker.id, default: 0] += 1
            talk = SceneTalk(title: sticker.title, point: CGPoint(x: p.x, y: p.y - 20 * stage.unit),
                             run: hops[sticker.id, default: 0])
        } label: {
            Group {
                if sticker.id == freshID {
                    MPClock(run: sticks, seconds: MP.M.StickBeat.total, waits: true) { t in
                        let f = StickMotion.frame(at: t)
                        art.rotationEffect(.radians(f.angle)).scaleEffect(f.scale)
                            .offset(y: f.lift).opacity(f.opacity)
                    }
                } else {
                    art.sceneArrival(0.32 + Double(index) * 0.04, anchor: .center)
                }
            }
            .rotationEffect(.radians(Self.tilts[index % Self.tilts.count]))
            .sceneHop(hops[sticker.id, default: 0])
            .frame(width: 52 * stage.unit, height: 50 * stage.unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .position(p)
        .zIndex(sticker.id == freshID ? 1 : 0)
    }
}

/// Albüm kâğıdındaki çıkartma: beyaz kenarlı, yuvarlak köşeli küçük resim.
struct PageSticker: View {
    let sticker: MPSticker
    let width: CGFloat

    var body: some View {
        let rim = width * 0.08
        StickerFace(sticker: sticker, width: width - 2 * rim, height: width * 1.06 - 2 * rim)
            .clipShape(RoundedRectangle(cornerRadius: width * 0.2, style: .continuous))
            .padding(.all, rim)
            .mpEdge(fill: MP.C.Pages.white, edge: MP.C.World.ground, radius: width * 0.26, width: width * 0.05)
            .accessibilityHidden(true)
    }
}

/// Çıkartmanın resmi, verilen kutuya kırpılmış. Başlık kapağında ad kesilmesin diye
/// mod simgesi çizilir; ad zaten yanında yazar.
struct StickerFace: View {
    let sticker: MPSticker
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        switch sticker.art {
        case .title(_, let tone, let modeSymbol, let worldSymbol, _, _):
            ZStack {
                tone.soft
                MPIcon(modeSymbol ?? worldSymbol, size: width * 0.46, weight: .semibold).foregroundStyle(tone.deep)
            }
            .frame(width: width, height: height)
        default:
            MPBookCover(art: sticker.art, width: width)
                .frame(width: width, height: height, alignment: .top)
                .clipped()
        }
    }
}

/// Açık albüm: kapak, iki sayfa, ortadaki halkalar. Tabanı tuvalin 4 birim üstünde.
private struct AlbumDrawing: View {
    let empty: Set<Int>

    var body: some View {
        Canvas { context, size in
            let p = MP.C.Pages.self
            let c = context.placed(size.width / 2, size.height * 128 / 132, scaleX: size.width / 232)
            c.oval(0, -1, 114, 5, MP.C.World.ground)
            c.box(-112, -124, 224, 124, 10, p.albumEdge)
            c.box(-112, -124, 224, 119, 10, p.album)
            c.box(-105, -121, 104, 112, 5, p.albumPage)
            c.box(1, -121, 104, 112, 5, p.albumPage)
            c.box(-8, -121, 7, 112, 0, MP.C.Room.ink.opacity(0.07))
            c.box(1, -121, 7, 112, 0, MP.C.Room.ink.opacity(0.07))
            for i in 0..<5 { c.box(-2.5, -112 + CGFloat(i) * 22, 5, 9, 2.5, p.albumEdge) }
            for i in empty {
                let x: CGFloat = [-80, -28, 28, 80][i % 4], y = -93 + CGFloat(i / 4) * 52
                c.stroke(Path(roundedRect: CGRect(x: x - 18, y: y - 19, width: 36, height: 38), cornerRadius: 9),
                         with: .color(p.slot), style: StrokeStyle(lineWidth: 1.6, dash: [4, 4]))
            }
        }
    }
}
