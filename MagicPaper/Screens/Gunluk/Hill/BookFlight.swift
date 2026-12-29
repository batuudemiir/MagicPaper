import SwiftUI

/// Raftaki kitap yerinden kalkar, yay çizip açılan sayfanın tepesine konar (karar:
/// 29 Aralık 2026, Batuhan). Sayfa altında bekler; kitap konunca sayfanın kendi kitabı görünür.
/// Hareketi Azalt'ta sayfa olağan geçişle açılır.
@MainActor
final class BookFlights: ObservableObject {
    struct Flight: Equatable {
        let run: Int
        let book: UUID
        let cover: String
        let focus: ClassicFocus
        let from: CGRect
        let isNight: Bool
        /// Konacağı yer; açılan sayfanın sahnesi bildirir.
        var to: CGRect?
        var departs = Date.distantFuture

        var seconds: Double { isNight ? MP.M.ShelfBeat.flightNight : MP.M.ShelfBeat.flight }
    }

    @Published private(set) var flight: Flight?
    private var runs = 0

    /// Masalı ya da seriyi açar; `from` dokunulan kapağın ekrandaki yeri.
    func open(_ item: ClassicItem, from: CGRect, isNight: Bool, router: MPRouter) {
        guard flight == nil else { return }
        MPHaptics.tap()
        let route: GunlukRoute = switch item {
        case .tale(let tale): .tale(tale.id)
        case .series(let series, _): .series(series.id)
        }
        guard !MP.M.reduceMotion, from.width > 1 else {
            router.masallarPath.append(route)
            return
        }
        if !isNight { MPSound.play(.page) }
        runs += 1
        flight = Flight(run: runs, book: item.id, cover: item.cover, focus: item.coverFocus, from: from, isNight: isNight)
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { router.masallarPath.append(route) }
    }

    func isFlying(_ book: UUID) -> Bool { flight?.book == book }

    func land(_ book: UUID, at frame: CGRect) {
        guard var now = flight, now.book == book, now.to == nil, frame.width > 1 else { return }
        now.to = frame
        now.departs = .now
        flight = now
    }

    func finish(_ run: Int) {
        if flight?.run == run { flight = nil }
    }
}

/// Uçan kitabın katmanı; sekmenin yığınının üstünde durur.
struct BookFlightLayer: View {
    @ObservedObject var flights: BookFlights

    var body: some View {
        GeometryReader { geo in
            if let flight = flights.flight {
                let origin = geo.frame(in: .global).origin
                TimelineView(.animation) { timeline in
                    let way = FlightPath(from: flight.from, to: flight.to ?? flight.from, arc: CGFloat(MP.M.ShelfBeat.arc) * geo.size.width / 282)
                    let pose = way.pose(at: flight.to == nil ? 0 : timeline.date.timeIntervalSince(flight.departs) / flight.seconds)
                    HomeBook(art: .image(flight.cover, focus: flight.focus), width: way.width)
                        .scaleEffect(pose.scale, anchor: .bottom)
                        .rotationEffect(.radians(pose.turn), anchor: .bottom)
                        .standing(at: CGPoint(x: pose.foot.x - origin.x, y: pose.foot.y - origin.y))
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: flights.flight) {
            guard let flight = flights.flight else { return }
            try? await Task.sleep(for: .seconds(flight.to == nil ? MP.M.ShelfBeat.lost : flight.seconds))
            if !Task.isCancelled { flights.finish(flight.run) }
        }
    }
}

/// Uçuşun yolu: ayak noktası bir yay çizer, kitap yolda büyür ve hafifçe yatar.
struct FlightPath {
    let from: CGRect
    let to: CGRect
    let arc: CGFloat

    struct Pose: Equatable {
        let foot: CGPoint
        let scale: CGFloat
        let turn: Double
    }

    /// Kitap büyük boyunda çizilir, küçülerek başlar: kapak yolda bulanmaz.
    var width: CGFloat { max(to.width, 1) }

    func pose(at progress: Double) -> Pose {
        let p = min(1, max(0, progress))
        let u = CGFloat(MPCurve.easeInOut(p))
        let up = CGFloat(sin(.pi * p))
        return Pose(foot: CGPoint(x: from.midX + (to.midX - from.midX) * u,
                                  y: from.maxY + (to.maxY - from.maxY) * u - arc * up),
                    scale: from.width / width * (1 - u) + u,
                    turn: p >= 1 ? 0 : -0.12 * sin(.pi * p))
    }
}

/// Uçan kitabın sahnede konacağı yer: kitapla aynı ölçüde, görünmez.
struct BookLanding: View {
    let book: UUID
    let width: CGFloat
    @EnvironmentObject private var flights: BookFlights

    var body: some View {
        Color.clear
            .frame(width: width, height: HomeBook.height(width: width))
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { flights.land(book, at: $0) }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Dokunulan şeyin ekrandaki yeri. Kaydırırken sayfayı yeniden çizdirmesin diye kutuda durur.
@MainActor
final class FrameBox {
    var frame = CGRect.zero
}

extension View {
    func mpFrame(in box: FrameBox) -> some View {
        onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { box.frame = $0 }
    }
}

/// Raftaki kapak: dokununca kitap açılan sayfanın tepesine uçar.
struct ShelfBookCard: View {
    let item: ClassicItem
    let width: CGFloat
    let height: CGFloat

    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var flights: BookFlights
    @Environment(\.pageInk) private var ink
    @State private var box = FrameBox()

    var body: some View {
        ClassicShelfCard(item: item, width: width, height: height) {
            // Kapak kartın tepesinde; altındaki adlar uçmaz.
            let cover = CGRect(x: box.frame.minX, y: box.frame.minY, width: width, height: height)
            flights.open(item, from: cover, isNight: ink.isNight, router: app.router)
        }
        .mpFrame(in: box)
    }
}
