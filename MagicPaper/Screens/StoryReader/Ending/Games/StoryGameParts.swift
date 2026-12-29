import SwiftUI

// Oyunların ortak parçaları: sürükleme, çizim, kâğıt kart, sıra noktaları.

/// Parmağın tuttuğu parça. Aynı anda tek parça tutulur.
struct GameHold<ID: Hashable>: Equatable {
    var id: ID?
    var pulled = CGSize.zero

    /// `start`'ta duran parçanın şimdiki yeri.
    func at(_ start: CGPoint, _ id: ID) -> CGPoint {
        self.id == id ? CGPoint(x: start.x + pulled.width, y: start.y + pulled.height) : start
    }
}

extension View {
    /// Parça sürüklenir ya da dokunulur. `drop` bırakıldığı yeri birimle verir; jest yarıda
    /// kesilirse parça yerine döner.
    func gameDrag<ID: Hashable>(_ id: ID, hold: Binding<GameHold<ID>>, from start: CGPoint, space: StoryGameSpace,
                                lift: @escaping () -> Void, tap: @escaping () -> Void,
                                drop: @escaping (CGPoint) -> Void) -> some View {
        func letGo() { withAnimation(MP.M.gated(MP.M.spring)) { hold.wrappedValue = GameHold() } }
        return contentShape(Rectangle())
            .mpGesture(DragGesture(minimumDistance: 0, coordinateSpace: .global)
                .onChanged { value in
                    let held = hold.wrappedValue.id
                    guard held == nil || held == id else { return }
                    guard held != nil || hypot(value.translation.width, value.translation.height) >= StoryGameSpace.tapSlop else { return }
                    lift()
                    hold.wrappedValue = GameHold(id: id, pulled: value.translation)
                }
                .onEnded { value in
                    if hold.wrappedValue.id == nil { return tap() }
                    guard hold.wrappedValue.id == id else { return }
                    letGo()
                    drop(space.units(CGPoint(x: start.x + value.translation.width, y: start.y + value.translation.height)))
                },
                settled: { if hold.wrappedValue.id == id { letGo() } })
    }

    /// Bekleyen çocuk için iş kendiliğinden olur; yardım yeniden saymaya başlar.
    func onGameHelp(_ host: StoryGameHost, _ work: @escaping () -> Void) -> some View {
        onChange(of: host.nudge) { _, nudge in
            guard nudge == .help else { return }
            host.touched()
            work()
        }
    }

    /// Oyunun tek parçası, ekran okuyucuda düğme. Sırası gelmeyen ya da işi biten parça gizli
    /// kalmakla yetinmez, adını ve düğmeliğini de bırakır: aynı adla iki düğme durmaz.
    func gameButton(_ label: String, hidden: Bool = false, action: @escaping () -> Void) -> some View {
        accessibilityElement(children: .ignore)
            .accessibilityLabel(hidden ? Text(verbatim: "") : Text(LocalizedStringKey(label)))
            .accessibilityAddTraits(hidden ? [] : .isButton)
            .accessibilityAction { if !hidden { action() } }
            .accessibilityHidden(hidden)
    }
}

/// Paketteki çizim, eni birimle. Yüklenene kadar yer tutmaz.
struct GamePicture: View {
    let image: UIImage?
    let width: Double
    let space: StoryGameSpace

    var body: some View {
        if let image {
            Image(uiImage: image).resizable().scaledToFit().frame(width: space.length(width))
        }
    }
}

/// Beyaz kenarlı kâğıt kart; içi kırpılır.
struct GamePaperCard<Content: View>: View {
    let size: CGSize
    let edge: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(width: size.width - edge * 2, height: size.height - edge * 2)
            .background(MP.C.World.leaves[2])
            .clipShape(RoundedRectangle(cornerRadius: MP.R.button - MP.S.x2, style: .continuous))
            .padding(edge)
            .background(MP.C.introPaper, in: RoundedRectangle(cornerRadius: MP.R.button, style: .continuous))
            .background {
                RoundedRectangle(cornerRadius: MP.R.button, style: .continuous).fill(MP.C.World.ground).offset(y: MP.E.width)
            }
    }
}

/// Kaçıncı ses, kaçıncı adım: dolu noktalar yapılanlar. Yalnız renkle değil, boyla da ayrılır.
struct GameDots: View {
    let count: Int
    let filled: Int
    /// Her noktanın çapı, birimle; verilmezse hepsi aynı.
    var sizes: [Double] = []
    var gap = 22.0
    let space: StoryGameSpace

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<count, id: \.self) { i in
                let isOn = i < filled, side = space.length((i < sizes.count ? sizes[i] : 11) * (isOn ? 1 : 0.8))
                Circle().fill(isOn ? MP.C.introPurple : MP.C.World.edgeOff.opacity(0.5))
                    .frame(width: side, height: side)
                    .frame(width: space.length(gap))
            }
        }
        .animation(MP.M.gated(MP.M.spring), value: filled)
        .accessibilityHidden(true)
    }
}

/// Oyunun alt yazısı: "Dinle", "4 adım".
struct GameCaption: View {
    let text: String

    var body: some View {
        Text(LocalizedStringKey(text)).mpText(.section).foregroundStyle(MP.C.introInk)
            .contentTransition(.opacity)
            .accessibilityHidden(true)
    }
}
