import StoryEngine
import SwiftUI

// Masal sonu sahnesinin oyuncuları: kahraman, tek cilt, yorgan, ayraç.

/// Masalın kahramanı. Kararı masalın kaydı verir, son sayfanın resmi değil (23 Aralık
/// 2026, Batuhan): masal beşliden biriyle yazıldıysa o, değilse Ragi. İkisi aynı karede durmaz.
enum EndingHero: Equatable {
    case friend(WorldFriend)
    case ragi

    init(companionID: String?) {
        self = WorldFriend(companionID: companionID).map(EndingHero.friend) ?? .ragi
    }

    var friend: WorldFriend? {
        if case .friend(let friend) = self { return friend }
        return nil
    }

    /// Kitabının rengi.
    var color: Color { friend?.color ?? MP.C.introPurple }

    /// Boyu, prototip biriminde.
    var height: Double {
        switch self {
        case .friend(let friend): Double(friend.stature) * 582 * 0.76
        case .ragi: 134
        }
    }

    /// Uyurken boyu: arkadaşlar yatar, Ragi'nin boyu aynı.
    var asleepHeight: Double { friend.map { EndingSleeper.of($0).height } ?? height }
}

/// Beş arkadaşın uyuyan çizimi (masal resimlerinin havuzundan). Kuklanın gözünü
/// kapatmak burnu ve kaşı da sıkıştırıyordu; uyuyan arkadaş hep bu çizimdir.
struct EndingSleeper {
    /// Çizimin içindeki dolu alan, resmin genişlik ve yüksekliğine oran.
    let box: CGRect
    /// Resmin en-boy oranı.
    let aspect: CGFloat
    /// Dolu alanın boyu, prototip biriminde: hepsi açık kitabın içine sığar.
    let height: Double

    static func of(_ friend: WorldFriend) -> EndingSleeper {
        switch friend {
        case .tarcin: .init(box: CGRect(x: 0.176, y: 0.110, width: 0.624, height: 0.827), aspect: 1.5, height: 140)
        case .yildiz: .init(box: CGRect(x: 0.089, y: 0.046, width: 0.765, height: 0.867), aspect: 1.0942, height: 150)
        case .bogurtlen: .init(box: CGRect(x: 0.037, y: 0.036, width: 0.930, height: 0.912), aspect: 2, height: 94)
        case .kestane: .init(box: CGRect(x: 0.221, y: 0.079, width: 0.553, height: 0.879), aspect: 1.5, height: 125)
        case .simit: .init(box: CGRect(x: 0.135, y: 0.074, width: 0.707, height: 0.854), aspect: 1.5, height: 127)
        }
    }

    static func resource(_ friend: WorldFriend) -> URL? {
        Bundle.main.url(forResource: "v4_\(friend.rawValue)_sleeping_r1", withExtension: "mpart")
    }

    @MainActor private static var loaded: (friend: WorldFriend, image: UIImage)?

    @MainActor static func image(_ friend: WorldFriend) -> UIImage? {
        loaded?.friend == friend ? loaded?.image : nil
    }

    /// Çizimi arka planda açar; ikinci çağrı hazır bulur. Yalnızca son arkadaş saklanır.
    @MainActor @discardableResult
    static func load(_ friend: WorldFriend) async -> UIImage? {
        if let image = image(friend) { return image }
        guard let url = resource(friend), let image = UIImage(contentsOfFile: url.path) else { return nil }
        let size = CGSize(width: 900, height: 900 * image.size.height / max(image.size.width, 1))
        guard let ready = await image.byPreparingThumbnail(ofSize: size) else { return nil }
        loaded = (friend, ready)
        return ready
    }
}

/// Sahnede kimler ve hangi masal var.
struct EndingCast: Equatable {
    let hero: EndingHero
    let mode: StoryMode?
    /// Kitabın etiketi: "Elif'in". Adsız masalda boş.
    let label: String

    init(hero: EndingHero, mode: StoryMode?, childName: String) {
        self.hero = hero
        self.mode = mode
        let name = childName.trimmingCharacters(in: .whitespaces)
        label = name.isEmpty ? "" : SeriesCopy.genitive(name)
    }

    init(story: Story) {
        self.init(hero: EndingHero(companionID: story.origin?.companionID), mode: story.origin?.mode, childName: story.childName)
    }

    /// Kitap kapanırken gök: "Masal hazır"daki renk.
    var sky: Color {
        switch mode {
        case .learning: MP.C.Creation.learningSky
        case .adventure: MP.C.Creation.adventureReady
        default: MP.C.World.lilac
        }
    }

    /// Kazanılanların göğü.
    var earnedSky: Color {
        switch mode {
        case .learning: MP.C.World.hedgehogSky
        case .adventure: MP.C.Creation.adventureSky
        default: MP.C.World.lilac
        }
    }
}

/// Kahramanın çizimi; alt kenarı ayağıdır.
struct EndingHeroFigure: View {
    enum Mood: Equatable { case awake, sleepy, asleep }

    let hero: EndingHero
    let height: CGFloat
    var mood = Mood.awake
    /// Artınca kendi hareketini bir kez oynar.
    var move = 0
    var lively = true

    @State private var sleeper: UIImage?

    var body: some View {
        Group {
            switch hero {
            case .friend(let friend):
                if mood == .asleep {
                    if let image = sleeper ?? EndingSleeper.image(friend) {
                        sleeping(friend, image)
                    } else {
                        // Boş görünümde `.task` hiç başlamaz; çizim açılana kadar yer tutar.
                        Color.clear.frame(width: height, height: height)
                    }
                } else {
                    FriendFigure(friend: friend, height: height, move: move, sleepy: mood == .sleepy ? 1 : 0, lively: lively)
                }
            case .ragi:
                ragi
            }
        }
        .accessibilityHidden(true)
        .task(id: mood) {
            guard mood == .asleep, sleeper == nil, let friend = hero.friend else { return }
            sleeper = await EndingSleeper.load(friend)
        }
    }

    /// Çerçevesi yalnızca çizimin dolu alanı: alt kenarı yattığı yerdir.
    private func sleeping(_ friend: WorldFriend, _ image: UIImage) -> some View {
        let art = EndingSleeper.of(friend)
        let full = CGSize(width: height / art.box.height * art.aspect, height: height / art.box.height)
        return Image(uiImage: image).resizable()
            .frame(width: full.width, height: full.height)
            .offset(x: -art.box.minX * full.width, y: -art.box.minY * full.height)
            .frame(width: full.width * art.box.width, height: height, alignment: .topLeading)
    }

    /// Ragi'nin çizimlerinde kenar boşluğu var; ayağı alt kenara oturtulur.
    @ViewBuilder private var ragi: some View {
        switch mood {
        case .awake: ragi(.cheer, image: CGSize(width: 800, height: 800), top: 23, bottom: 780, act: move > 0 ? .leap : .idle)
        case .sleepy: ragi(.front, image: CGSize(width: 827, height: 1024), top: 15, bottom: 1009, act: .idle)
        case .asleep: ragi(.sleeping, image: CGSize(width: 972, height: 1024), top: 15, bottom: 1009, act: .sleep)
        }
    }

    private func ragi(_ mascot: Mascot, image: CGSize, top: CGFloat, bottom: CGFloat, act: RagiAct) -> some View {
        let scale = height / (bottom - top)
        return MascotImage(mascot: mascot, width: image.width * scale, act: lively ? act : .still)
            .id(act == .leap ? move : 0)
            .frame(width: image.width * scale, height: image.height * scale)
            .offset(y: (image.height - bottom) * scale)
            .frame(height: height, alignment: .bottom)
    }
}

/// Küçük kitap: seri bölümü ya da son okunan masallardan biri, üstünde sayısı.
struct EndingSmallBook: View {
    let art: MPBookCover.Art
    let number: Int
    let width: CGFloat

    var body: some View {
        MPBookCover(art: art, width: width)
            // Başlık kapağın üstünde; sayı altta durur, onu örtmez.
            .overlay(alignment: .bottom) {
                Text(verbatim: "\(number)")
                    .font(MP.F.displayHeavy(width * 0.36))
                    .foregroundStyle(MP.C.introPurple)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .frame(width: width * 0.6, height: width * 0.6)
                    .background(MP.C.introPaper, in: Circle())
                    .padding(.bottom, width * 0.08)
            }
            .dynamicTypeSize(.large)
    }
}

/// Beş bölümün tek cildi: kalın, sırtında bölüm sayısı kadar bant.
struct EndingVolume: View {
    let art: MPBookCover.Art?
    let bands: Int
    let width: CGFloat

    var body: some View {
        ZStack(alignment: .leading) {
            ForEach(0..<4, id: \.self) { i in
                RoundedRectangle(cornerRadius: MPRadius.md, style: .continuous)
                    .fill(i.isMultiple(of: 2) ? MPColor.backgroundSurface : MPWorldTone.peach.edge)
                    .frame(width: width, height: width * MPBookCover.aspect)
                    .offset(x: CGFloat(4 - i) * MP.S.x1, y: CGFloat(4 - i) * MP.S.x1)
            }
            if let art { MPBookCover(art: art, width: width, edge: MPWorldTone.peach.edge) }
            VStack(spacing: MP.S.x3) {
                ForEach(0..<max(bands, 1), id: \.self) { _ in
                    Capsule().fill(MPWorldTone.yellow.soft).frame(width: MP.S.x2, height: MP.S.x1)
                }
            }
            .padding(MP.S.x1)
            .background(MPWorldTone.peach.deep, in: RoundedRectangle(cornerRadius: MPRadius.xs, style: .continuous))
            // Sırt kapağın dışına taşar: başlığın ilk harfine değmez.
            .offset(x: -MP.S.x2)
        }
        .accessibilityHidden(true)
    }
}

/// Çocuğun çektiği yorganın son hâli: gövdeyi örter, yüzü açık bırakır. `x` prototip
/// biriminde ve ortadan; `y` uyuyanın boyuna oran, yattığı yerden yukarı.
struct EndingTuck: Equatable {
    /// Yorganın ucu, sonra üst kenarın iki tutamacı (uç yanı ve sırt yanı).
    let tip, far, near: CGPoint

    static func of(_ hero: EndingHero) -> EndingTuck {
        switch hero {
        case .friend(.tarcin): .init(tip: CGPoint(x: -84, y: 0.40), far: CGPoint(x: -66, y: 1.12), near: CGPoint(x: 20, y: 0.10))
        case .friend(.yildiz): .init(tip: CGPoint(x: -78, y: 0.34), far: CGPoint(x: -40, y: 0.68), near: CGPoint(x: 44, y: 0.68))
        case .friend(.bogurtlen): .init(tip: CGPoint(x: -14, y: 0.12), far: CGPoint(x: 6, y: 1.12), near: CGPoint(x: 84, y: 1.10))
        case .friend(.kestane): .init(tip: CGPoint(x: -74, y: 0.36), far: CGPoint(x: -44, y: 0.92), near: CGPoint(x: 50, y: 0.92))
        case .friend(.simit): .init(tip: CGPoint(x: -84, y: 0.38), far: CGPoint(x: -62, y: 1.02), near: CGPoint(x: 16, y: 0.12))
        case .ragi: .init(tip: CGPoint(x: -84, y: 0.22), far: CGPoint(x: -40, y: 0.28), near: CGPoint(x: 44, y: 0.28))
        }
    }
}

/// Uyku öncesinde sağ sayfa kalkar, yorgan gibi kahramanın üstüne iner. Alt kenarın
/// ortası kitabın sırtıdır; ölçü prototip birimi.
struct EndingBlanket: View {
    /// 0 yatan sayfa, 1 örtülü.
    let covered: Double
    let heroHeight: Double
    let breath: Double
    /// Yorganı çocuk çekiyorsa kahramana göre örtülür; `nil` ise bilinen kıvrım.
    var tuck: EndingTuck?

    var body: some View {
        Canvas { context, size in
            guard covered > 0 else { return }
            var c = context
            let unit = size.width / 260
            c.translateBy(x: size.width / 2, y: size.height - 20 * unit)
            c.scaleBy(x: unit, y: unit)
            c.fill(sheet(shift: -8), with: .color(MP.C.World.edgeLilac))
            let top = sheet(shift: 0)
            c.fill(top, with: .color(MP.C.introPaper))
            c.clip(to: top)
            let tip = tipX, high = rise
            for i in 0..<3 {
                let k = Double(i)
                if let tuck {
                    var line = Path()
                    edge(tuck, shift: 14 + k * 11, in: &line)
                    c.stroke(line, with: .color(MP.C.Creation.pageLine), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    continue
                }
                var line = Path()
                line.move(to: CGPoint(x: 92, y: -14 + k * 3))
                line.addQuadCurve(to: CGPoint(x: tip + 8, y: mix(-14, high * 0.5 + 14 + k * 11)),
                                  control: CGPoint(x: mix(98, 32), y: high * 1.3 + 14 + k * 13))
                c.stroke(line, with: .color(MP.C.Creation.pageLine), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            }
        }
        .accessibilityHidden(true)
    }

    private var tipX: Double { mix(104, tuck.map { Double($0.tip.x) } ?? -74) }
    private var rise: Double { -46 * EndingMotion.arc(covered) - mix(24, heroHeight * 0.36) * breath }
    private func mix(_ a: Double, _ b: Double) -> Double { EndingMotion.mix(a, b, covered) }

    /// Üst kenar: yatan sayfadan kahramanın üstündeki yerine, yolda havalanarak.
    private func edge(_ tuck: EndingTuck, shift: Double, in p: inout Path) {
        let lift = 60 * EndingMotion.arc(covered)
        func at(_ point: CGPoint, from x: Double, y: Double, lift: Double) -> CGPoint {
            CGPoint(x: mix(x, Double(point.x)), y: mix(y, -10 - Double(point.y) * heroHeight * breath) - lift)
        }
        p.move(to: CGPoint(x: 98, y: -20 + shift / 4))
        let near = at(tuck.near, from: 100, y: -35, lift: lift), far = at(tuck.far, from: 102, y: -35, lift: lift)
        let tip = at(tuck.tip, from: 104, y: -20, lift: lift / 2)
        p.addCurve(to: CGPoint(x: tip.x, y: tip.y + shift / 2), control1: CGPoint(x: near.x, y: near.y + shift),
                   control2: CGPoint(x: far.x, y: far.y + shift))
    }

    private func sheet(shift: Double) -> Path {
        var p = Path()
        if let tuck {
            edge(tuck, shift: shift, in: &p)
        } else {
            p.move(to: CGPoint(x: 98, y: -20 + shift / 4))
            p.addQuadCurve(to: CGPoint(x: tipX, y: mix(-20, rise * 0.62 + 5) + shift / 2),
                           control: CGPoint(x: mix(100, 34), y: rise * 1.45 + shift))
        }
        p.addQuadCurve(to: CGPoint(x: tipX + 8, y: mix(-16, -3)), control: CGPoint(x: tipX - 8 * covered, y: -8))
        p.addQuadCurve(to: CGPoint(x: 98, y: -14), control: CGPoint(x: 20, y: 8))
        p.closeSubpath()
        return p
    }
}

/// Kumaş ayraç: ucu çatallı.
struct EndingRibbon: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - rect.width * 0.55))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
