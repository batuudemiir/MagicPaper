import SwiftUI

/// Çevrilen albüm: kapağı bir kez açılır, sonra yapraklar ortadaki halkaların çevresinde döner.
/// Hareketi Azalt'ta açık başlar, sayfa olduğu yerde değişir.
struct AlbumBook: View {
    let spreads: [AlbumSpread]
    let page: Int
    let width: CGFloat
    let lifted: MPSticker?
    /// Bu açılışta yapışan çıkartma.
    let freshID: String?
    let sticks: Int
    let landings: Int
    let table: Namespace.ID
    /// Kapak açıldı.
    let onOpened: () -> Void
    let onPick: (MPSticker) -> Void
    let onTurn: (Int) -> Void

    /// Dönen yaprak: hangi sayfadan hangisine.
    private struct Leaf: Equatable {
        let from: Int
        let to: Int
        var isForward: Bool { to > from }
    }

    @State private var leaf: Leaf?
    /// Yaprağın dönüşü, 0...1.
    @State private var turned: Double = 0
    /// Duran sayfa; yaprak dönerken eskisi.
    @State private var shown: Int?
    /// Kapağın açılışı, 0...1.
    @State private var cover: Double = 0
    @State private var isOpen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill

    static let size = CGSize(width: 264, height: 246)
    private var unit: CGFloat { width / Self.size.width }
    private var still: Bool { reduceMotion || holdsStill }
    private var opened: Bool { isOpen || still }

    var body: some View {
        let now = shown ?? page
        HStack(spacing: 0) {
            half(leaf.map { $0.isForward ? $0.from : $0.to } ?? now, .left).opacity(opened ? 1 : 0)
            half(leaf.map { $0.isForward ? $0.to : $0.from } ?? now, .right)
        }
        .overlay(alignment: leaf?.isForward == false ? .leading : .trailing) { turningLeaf(now) }
        .overlay { AlbumRings(unit: unit).opacity(opened ? 1 : 0) }
        .frame(width: width, height: Self.size.height * unit)
        // Kapalı albüm ortada durur, açılırken yerine kayar.
        .offset(x: opened ? 0 : -width / 4 * (1 - cover))
        .mpPose(on: landings, seconds: MP.M.cardSettle, anchor: .bottom, pose: MPMoment.settle(at:))
        .contentShape(Rectangle())
        .simultaneousGesture(DragGesture(minimumDistance: 20).onEnded { drag in
            let x = drag.translation.width
            guard leaf == nil, opened, abs(x) > 36, abs(x) > abs(drag.translation.height) else { return }
            onTurn(page + (x < 0 ? 1 : -1))
        })
        .onChange(of: page) { old, new in flip(from: leaf?.to ?? old, to: new) }
        .onAppear(perform: open)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Çıkartma albümü")
    }

    private func half(_ spread: Int, _ side: AlbumHalf.Side) -> some View {
        AlbumHalf(spread: spreads[min(max(spread, 0), spreads.count - 1)], side: side, unit: unit, lifted: lifted, freshID: freshID,
                  sticks: sticks, landings: landings, table: leaf == nil && opened ? table : nil, onPick: onPick)
    }

    @ViewBuilder
    private func turningLeaf(_ now: Int) -> some View {
        if let leaf {
            TurningLeaf(progress: turned, isForward: leaf.isForward) {
                half(leaf.from, leaf.isForward ? .right : .left)
            } back: {
                half(leaf.to, leaf.isForward ? .left : .right)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        } else if !opened {
            TurningLeaf(progress: cover, isForward: true) {
                AlbumCover(unit: unit)
            } back: {
                half(now, .left)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private func open() {
        shown = page
        guard !opened else { return onOpened() }
        withAnimation(MP.M.AlbumBeat.open) { cover = 1 } completion: {
            isOpen = true
            onOpened()
        }
    }

    private func flip(from old: Int, to new: Int) {
        guard !still, opened, old != new else {
            leaf = nil
            shown = new
            return
        }
        turned = 0
        leaf = Leaf(from: old, to: new)
        withAnimation(MP.M.AlbumBeat.turn) { turned = 1 } completion: {
            // Yaprak dönerken yeniden çevrildiyse sonraki dönüş kendi işini bitirir.
            guard leaf?.to == new else { return }
            leaf = nil
            shown = new
        }
    }
}

/// Ortadaki halkaların çevresinde dönen yaprak: yarı yolda arka yüzü görünür.
private struct TurningLeaf<Front: View, Back: View>: View, Animatable {
    var progress: Double
    let isForward: Bool
    @ViewBuilder let front: Front
    @ViewBuilder let back: Back

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let isBack = progress > 0.5
        ZStack {
            front.opacity(isBack ? 0 : 1)
            back.scaleEffect(x: -1).opacity(isBack ? 1 : 0)
        }
        .rotation3DEffect(.degrees((isForward ? -180 : 180) * progress), axis: (x: 0, y: 1, z: 0),
                          anchor: isForward ? .leading : .trailing, perspective: 0.4)
    }
}

/// Albümün bir yarısı: kapağın kenarı, kâğıdı ve altı çıkartma yeri.
private struct AlbumHalf: View {
    enum Side { case left, right }

    let spread: AlbumSpread
    let side: Side
    let unit: CGFloat
    let lifted: MPSticker?
    let freshID: String?
    let sticks: Int
    let landings: Int
    /// Dönen yaprakta yok: kalkan çıkartma yalnız duran sayfaya döner.
    let table: Namespace.ID?
    let onPick: (MPSticker) -> Void

    static let size = CGSize(width: 132, height: 246)
    private static let slot = CGSize(width: 48, height: 62)

    var body: some View {
        let first = side == .left ? 0 : MPStickerAlbum.slots / 2
        VStack(spacing: 9 * unit) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 8 * unit) {
                    ForEach(0..<2, id: \.self) { slot(first + row * 2 + $0) }
                }
            }
        }
        .frame(width: 125 * unit, height: 232 * unit)
        .background { paper }
        .padding(side == .left ? .leading : .trailing, 7 * unit)
        .frame(width: Self.size.width * unit, height: Self.size.height * unit)
        .background { AlbumBoard(side: side, unit: unit) }
    }

    private var paper: some View {
        let shape = AlbumBoard.shape(side, radius: 11 * unit)
        return shape.fill(MP.C.Pages.albumPage)
            .overlay(alignment: side == .left ? .trailing : .leading) {
                LinearGradient(colors: [MP.C.Room.ink.opacity(0), MP.C.Room.ink.opacity(0.14)],
                               startPoint: side == .left ? .leading : .trailing, endPoint: side == .left ? .trailing : .leading)
                    .frame(width: 10 * unit)
            }
    }

    @ViewBuilder
    private func slot(_ index: Int) -> some View {
        let sticker = spread.stickers.indices.contains(index) ? spread.stickers[index] : nil
        let isAway = sticker == nil || sticker?.id == lifted?.id || (sticker?.id == freshID && landings == 0)
        ZStack {
            RoundedRectangle(cornerRadius: 15 * unit, style: .continuous)
                .strokeBorder(MP.C.Pages.slot, style: StrokeStyle(lineWidth: 2 * unit, dash: [5 * unit, 4 * unit]))
                .frame(width: (Self.slot.width - 4) * unit, height: (Self.slot.height - 4) * unit)
                .opacity(isAway ? 1 : 0)
                .accessibilityHidden(true)
            if let sticker, sticker.id != lifted?.id {
                Button { onPick(sticker) } label: { face(sticker).contentShape(Rectangle()) }
                    .buttonStyle(MPPressStyle())
                    .accessibilityLabel("\(sticker.title) çıkartması")
                    .accessibilityHint("Çıkartmayı büyütür")
            }
        }
        .frame(width: Self.slot.width * unit, height: Self.slot.height * unit)
        .zIndex(sticker?.id == freshID ? 1 : 0)
    }

    @ViewBuilder
    private func face(_ sticker: MPSticker) -> some View {
        if sticker.id == freshID {
            MPClock(run: sticks, seconds: MP.M.StickBeat.total, waits: true) { t in
                let f = StickMotion.frame(at: t)
                matched(sticker).rotationEffect(.radians(f.angle)).scaleEffect(f.scale).offset(y: f.lift).opacity(f.opacity)
            }
            .overlay { if landings > 0 { PaperBurst().allowsHitTesting(false) } }
        } else {
            matched(sticker)
        }
    }

    @ViewBuilder
    private func matched(_ sticker: MPSticker) -> some View {
        if let table {
            AlbumSticker(sticker: sticker).matchedGeometryEffect(id: sticker.id, in: table)
        } else {
            AlbumSticker(sticker: sticker)
        }
    }
}

/// Kapağın bir yarısı ve sert alt kenarı.
private struct AlbumBoard: View {
    let side: AlbumHalf.Side
    let unit: CGFloat
    var color = MP.C.Pages.album

    static func shape(_ side: AlbumHalf.Side, radius: CGFloat) -> UnevenRoundedRectangle {
        side == .left ? UnevenRoundedRectangle(topLeadingRadius: radius, bottomLeadingRadius: radius, style: .continuous)
                      : UnevenRoundedRectangle(bottomTrailingRadius: radius, topTrailingRadius: radius, style: .continuous)
    }

    var body: some View {
        let shape = Self.shape(side, radius: 16 * unit)
        shape.fill(color)
            .background { shape.fill(MP.C.Pages.albumEdge).offset(y: 5 * unit) }
    }
}

/// Kapalı albümün önü.
private struct AlbumCover: View {
    let unit: CGFloat

    var body: some View {
        AlbumBoard(side: .right, unit: unit)
            .frame(width: AlbumHalf.size.width * unit, height: AlbumHalf.size.height * unit)
            .overlay {
                PaperStar().fill(MP.C.introStar).frame(width: 64 * unit, height: 64 * unit)
            }
    }
}

/// İki sayfayı tutan halkalar.
private struct AlbumRings: View {
    let unit: CGFloat

    var body: some View {
        VStack {
            ForEach(0..<4, id: \.self) { index in
                if index > 0 { Spacer(minLength: 0) }
                Capsule().fill(MP.C.Pages.albumEdge).frame(width: 12 * unit, height: 8 * unit)
            }
        }
        .frame(height: 202 * unit)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Albümdeki çıkartma: beyaz kenarlı, yuvarlak köşeli; bulunduğu yeri doldurur.
struct AlbumSticker: View {
    let sticker: MPSticker

    var body: some View {
        GeometryReader { geo in
            let rim = geo.size.width * 0.075, radius = geo.size.width * 0.3
            StickerFace(sticker: sticker, width: max(1, geo.size.width - 2 * rim), height: max(1, geo.size.height - 2 * rim))
                .clipShape(RoundedRectangle(cornerRadius: radius - rim, style: .continuous))
                .padding(rim)
                .mpEdge(fill: MP.C.Pages.white, edge: MP.C.World.ground, radius: radius, width: geo.size.width * 0.05)
        }
        .accessibilityHidden(true)
    }
}
