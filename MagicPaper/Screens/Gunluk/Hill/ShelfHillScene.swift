import SwiftUI

/// Sahnedeki raf işareti: tepenin eğiminde durur, dokununca kendi hareketini yapar.
struct SceneShelfMark: View {
    let shelf: ClassicShelf?
    let stage: RoomStage
    /// 282'lik tasarımda yatay yeri ve boyu.
    let x: CGFloat
    let scale: CGFloat
    let isNight: Bool
    /// Dışarıdan da kıpırdatılır (içinden kitap çıkarken).
    var nudges = 0

    @State private var taps = 0

    var body: some View {
        let foot = stage.at(x), u = stage.unit
        ShelfMarkView(mark: ShelfMark(shelf), unit: scale * u, isNight: isNight, taps: taps + nudges, lives: !stage.isAway)
            .contentShape(Rectangle())
            .overlay {
                Button {
                    taps += 1
                    guard !isNight else { return }
                    MPHaptics.tap()
                    MPSound.play(.twinkle)
                } label: { Color.clear.contentShape(Rectangle()) }
                .buttonStyle(.plain)
                .frame(width: max(84 * scale * u, MP.S.tapMin))
            }
            .rotationEffect(.radians(stage.slope(x)), anchor: .bottom)
            .sceneArrival(0.08)
            .standing(at: CGPoint(x: foot.x, y: foot.y + (3 + ShelfMarkView.footRoom * scale) * u))
            .accessibilityHidden(true)
    }
}

/// Rafın tepesi: ortada işareti. "Bana bir masal seç" deyince işaret yana çekilir, içinden
/// bir kitap çıkıp yanına konar. Kitaba dokununca masalın sayfasına uçar.
struct ShelfHillScene: View {
    let shelf: ClassicShelf?
    let pick: ClassicItem?
    /// Kaçıncı seçim; işaret her seçimde kıpırdar.
    let picks: Int
    let stage: RoomStage
    let isNight: Bool

    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var flights: BookFlights
    @Environment(\.mpReaderZoom) private var zoom
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var box = FrameBox()

    static let bookWidth: CGFloat = 76

    var body: some View {
        let u = stage.unit
        ZStack(alignment: .topLeading) {
            HillScenery(stage: stage, isNight: isNight, trees: [.init(x: 8, scale: 0.7), .init(x: 274, scale: 0.8, leaf: 1)])
            SceneShelfMark(shelf: shelf, stage: stage, x: pick == nil ? 141 : 92, scale: 1.18, isNight: isNight, nudges: picks)
            if let pick {
                let foot = stage.at(204)
                let anchor = UnitPoint(x: foot.x / max(stage.width, 1), y: foot.y / max(stage.height, 1))
                Button { flights.open(pick, from: box.frame, isNight: isNight, router: app.router) } label: {
                    HomeBook(art: .image(pick.cover, focus: pick.coverFocus), width: Self.bookWidth * u)
                        .mpZoomSource(pick.id.uuidString, in: zoom)
                        .contentShape(Rectangle())
                        .mpFrame(in: box)
                }
                .buttonStyle(MPPressStyle())
                .background(alignment: .bottom) { GroundShadow(width: 80 * u).offset(x: 3 * u, y: 4 * u) }
                .rotationEffect(.radians(stage.slope(204)), anchor: .bottom)
                .standing(at: CGPoint(x: foot.x, y: foot.y + 5 * u))
                .id("\(pick.id)-\(picks)")
                .transition(reduceMotion ? .opacity : .asymmetric(
                    insertion: .modifier(active: PickedBook(progress: 0, unit: u, anchor: anchor), identity: PickedBook(progress: 1, unit: u, anchor: anchor))
                        .animation(MP.M.ShelfBeat.pickFlight),
                    removal: .offset(x: 126 * u).combined(with: .opacity)))
            }
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .accessibilityHidden(true)
    }
}

/// İşaretin içinden çıkan kitap: küçük başlar, yay çizer, yanına konar.
private struct PickedBook: ViewModifier, Animatable {
    var progress: Double
    let unit: CGFloat
    /// Kitabın ayağı, sahnenin içinde.
    let anchor: UnitPoint

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let p = min(1, max(0, progress)), left = CGFloat(1 - p)
        content
            .scaleEffect(0.25 + 0.75 * CGFloat(MPCurve.easeOut(p)), anchor: anchor)
            .rotationEffect(.radians(-0.9 * (1 - p)), anchor: anchor)
            .offset(x: -112 * left * unit, y: (-70 * CGFloat(sin(.pi * p)) - 12 * left) * unit)
            .opacity(p <= 0 ? 0 : 1)
    }
}

/// "Bana bir masal seç": önce çocuğun yaşına uyan, sonra kapağı çizilmiş, sonra okunmamış.
/// Raftakiler bitmeden aynı masal ikinci kez çıkmaz.
enum ShelfPicker {
    static func pick(from items: [ClassicItem], seen: [UUID], age: Int?, read: Set<UUID>, pending: Set<String>,
                     roll: (Int) -> Int = { Int.random(in: 0..<$0) }) -> ClassicItem? {
        var pool = items.filter { !seen.contains($0.id) }
        if pool.isEmpty { pool = items.count > 1 ? items.filter { $0.id != seen.last } : items }
        guard !pool.isEmpty else { return nil }
        func score(_ item: ClassicItem) -> Int {
            ((age.map(item.fits(age:)) ?? true) ? 4 : 0) + (pending.contains(item.cover) ? 0 : 2) + (read.contains(item.id) ? 0 : 1)
        }
        let best = pool.map(score).max() ?? 0
        let front = pool.filter { score($0) == best }
        return front[min(max(roll(front.count), 0), front.count - 1)]
    }
}

/// Rafın süzgeci. Çip yalnızca rafı daraltıyorsa görünür: boş sonuç veren ya da hiçbir şeyi
/// elemeyen süzgeç çizilmez.
enum ShelfFilter: Hashable {
    case all, short, series, voiced
    case age(MPAgeRange)

    var title: String {
        switch self {
        case .all: "Hepsi"
        case .short: "5 dakika"
        case .series: "Seriler"
        case .voiced: "Sesli"
        case .age(let band): band.title
        }
    }

    func matches(_ item: ClassicItem, isVoiced: (UUID) -> Bool) -> Bool {
        switch self {
        case .all: return true
        case .short:
            guard case .tale(let tale) = item else { return false }
            return tale.minutes <= 5
        case .series:
            if case .series = item { return true }
            return false
        case .voiced:
            guard case .tale(let tale) = item else { return false }
            return isVoiced(tale.id)
        case .age(let range):
            return item.ageMin <= range.band.upperBound && item.ageMax >= range.band.lowerBound
        }
    }

    static func options(for items: [ClassicItem], isVoiced: (UUID) -> Bool) -> [ShelfFilter] {
        let all: [ShelfFilter] = [.short] + MPAgeRange.allCases.map(ShelfFilter.age) + [.series, .voiced]
        let useful = all.filter { filter in
            let count = items.filter { filter.matches($0, isVoiced: isVoiced) }.count
            return count > 0 && count < items.count
        }
        return useful.isEmpty ? [] : [.all] + useful
    }
}
