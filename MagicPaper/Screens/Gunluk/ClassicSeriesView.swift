import SwiftUI

/// Serinin sayfası (karar: 29 Aralık 2026, Batuhan): bölümler tepede kitap kitap sıralanır.
/// Okunanda yeşil onay, sıradaki ortada büyük, kalanlar soluk. Bölümlerin hepsi açık.
struct ClassicSeriesView: View {
    let series: ClassicSeries
    @Binding var path: [GunlukRoute]

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var library = ClassicsLibrary.shared
    @ObservedObject private var favorites = MPFavorites.shared
    @State private var isNight = KidNight.isNight()
    @State private var scroll = HillScroll()
    @State private var selected: Int
    @State private var settled: Bool

    private static let scene: CGFloat = 132
    private let episodes: [ClassicTale]

    init(series: ClassicSeries, path: Binding<[GunlukRoute]>, arrivesFlying: Bool = false) {
        self.series = series
        _path = path
        let library = ClassicsLibrary.shared
        episodes = library.catalog.episodes(of: series.id)
        _selected = State(initialValue: Self.next(in: episodes, series: series))
        _settled = State(initialValue: arrivesFlying)
    }

    private var ink: HomeInk { HomeInk(isNight: isNight) }

    @MainActor
    private static func next(in episodes: [ClassicTale], series: ClassicSeries) -> Int {
        let id = ClassicsLibrary.shared.nextEpisode(of: series.id)?.id
        return episodes.firstIndex { $0.id == id } ?? 0
    }

    var body: some View {
        let states = episodes.map { library.state(of: $0) }
        let saved = favorites.contains(series.id)
        HillPaperPage(sky: .kid(MP.C.Shelves.series, isNight: isNight, scene: Self.scene),
                      sceneHeight: Self.scene, apron: 10, spacing: MPSpacing.xxxl,
                      bottomPadding: GunlukLayout.bottomClearance, rises: true, scroll: scroll, settled: settled) {
            HillPageHeader(title: series.title, isNight: isNight) {
                if !path.isEmpty { path.removeLast() }
            } trailing: {
                MPCircleButton(systemImage: saved ? "checkmark" : "plus",
                               accessibilityLabel: saved ? "Listemden çıkar" : "Listeme ekle") {
                    let now = favorites.toggle(series.id)
                    MPHaptics.tap()
                    app.showToast(now ? "Listene eklendi" : "Listenden çıkarıldı", symbol: now ? "checkmark" : "minus")
                }
            }
        } scene: { stage in
            SeriesHillScene(series: series, episodes: episodes, states: states, selected: selected, arrivesFlying: settled,
                            stage: stage, isNight: isNight, onSelect: select) { read(selected) }
        } content: {
            if episodes.indices.contains(selected) {
                words(episodes[selected], states[selected])
            }
            GunlukSection(title: "\(episodes.count) \(series.unitName)") {
                VStack(spacing: MPSpacing.sm) {
                    ForEach(Array(episodes.enumerated()), id: \.element.id) { index, episode in
                        EpisodeListRow(number: index + 1, unit: series.unitName, episode: episode,
                                       status: states[index].status, isOn: index == selected) {
                            select(index)
                            scroll.go()
                        }
                    }
                }
            }
            GunlukSection(title: "Seri hakkında") {
                VStack(alignment: .leading, spacing: MPSpacing.md) {
                    Text(series.summary).mpText(.body).foregroundStyle(ink.title)
                    Text(series.creditLine).mpText(.footnote).foregroundStyle(ink.muted)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .mpKidNight($isNight)
        .toolbar(.hidden, for: .navigationBar)
        // Okuyucudan dönünce sıradaki bölüm ortaya gelir.
        .onChange(of: library.nextEpisode(of: series.id)?.id) { _, _ in
            withAnimation(MP.M.gated(MP.M.Hill.settle)) { selected = Self.next(in: episodes, series: series) }
        }
    }

    private func words(_ episode: ClassicTale, _ state: ClassicsLibrary.EpisodeState) -> some View {
        HillWords(eyebrow: EpisodeWords.eyebrow(number: selected + 1, unit: series.unitName, status: state.status),
                  title: episode.title, note: "\(series.byline) · \(episode.minutes) dk · \(series.ageLabel)") {
            HillMainButton(title: EpisodeWords.action(number: selected + 1, status: state.status)) { read(selected) }
        }
    }

    private func select(_ index: Int) {
        let next = min(max(index, 0), episodes.count - 1)
        guard next != selected else { return }
        MPHaptics.selection()
        if !isNight { MPSound.play(.page) }
        withAnimation(MP.M.gated(MP.M.Hill.settle)) { selected = next }
    }

    private func read(_ index: Int) {
        guard episodes.indices.contains(index) else { return }
        app.readerZoomID = episodes[index].id
        app.readClassic(episodes[index])
    }
}

/// Bölümün sözleri: nerede olduğu ve düğmenin adı.
enum EpisodeWords {
    static func status(_ status: ClassicsLibrary.EpisodeState.Status) -> String {
        switch status {
        case .finished: "okundu"
        case .current: "kaldığın yer"
        case .unread: "okunmadı"
        }
    }

    static func eyebrow(number: Int, unit: String, status: ClassicsLibrary.EpisodeState.Status) -> String {
        "\(number). \(unit)" + (status == .unread ? "" : ", \(self.status(status))")
    }

    static func action(number: Int, status: ClassicsLibrary.EpisodeState.Status) -> String {
        switch status {
        case .current: "Kaldığın yerden devam et"
        case .finished: "Yeniden oku"
        case .unread: number == 1 ? "Okumaya başla" : "Bunu oku"
        }
    }
}

/// Tepedeki bölümlerin yeri: seçili ortada büyük, yandakiler küçük ve sıkışık.
enum EpisodeHill {
    static let width: CGFloat = 82
    static let side: CGFloat = 40.0 / 82

    static func window(around selected: Int, count: Int) -> [Int] {
        guard count > 0 else { return [] }
        return Array(max(0, selected - 3)...min(count - 1, max(0, selected + 3)))
    }

    /// 282'lik tasarımda yatay yer.
    static func x(_ away: Int) -> CGFloat {
        let steps = CGFloat(abs(away))
        return 141 + (away < 0 ? -1 : 1) * (min(1, steps) * 68 + max(0, steps - 1) * 49)
    }
}

private struct SeriesHillScene: View {
    let series: ClassicSeries
    let episodes: [ClassicTale]
    let states: [ClassicsLibrary.EpisodeState]
    let selected: Int
    let arrivesFlying: Bool
    let stage: RoomStage
    let isNight: Bool
    let onSelect: (Int) -> Void
    let onRead: () -> Void

    @EnvironmentObject private var flights: BookFlights
    @Environment(\.mpReaderZoom) private var zoom
    @State private var landings = 0

    var body: some View {
        let foot = stage.at(141), u = stage.unit
        let flying = flights.isFlying(series.id)
        ZStack(alignment: .topLeading) {
            HillScenery(stage: stage, isNight: isNight, moonY: 14)
            BookLanding(book: series.id, width: EpisodeHill.width * u)
                .standing(at: CGPoint(x: foot.x, y: foot.y + 4 * u))
            ForEach(EpisodeHill.window(around: selected, count: episodes.count), id: \.self) { index in
                book(index, hidden: flying && index == selected)
            }
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .contentShape(Rectangle())
        .simultaneousGesture(DragGesture(minimumDistance: 20).onEnded { drag in
            let x = drag.translation.width
            guard abs(x) > 34, abs(x) > abs(drag.translation.height) else { return }
            onSelect(selected + (x < 0 ? 1 : -1))
        })
        .accessibilityHidden(true)
        .onChange(of: flying) { was, now in if was && !now { landings += 1 } }
    }

    private func book(_ index: Int, hidden: Bool) -> some View {
        let away = index - selected, isOn = away == 0
        let u = stage.unit, x = EpisodeHill.x(away), foot = stage.at(x)
        let scale = isOn ? 1 : EpisodeHill.side
        return ZStack(alignment: .topLeading) {
            GroundShadow(width: EpisodeHill.width * scale * u)
                .position(x: foot.x + 2 * u, y: foot.y + 3 * u)
            Button {
                if isOn {
                    MPHaptics.tap()
                    onRead()
                } else {
                    onSelect(index)
                }
            } label: {
                HomeBook(art: .image(series.cover, focus: series.coverFocus), width: EpisodeHill.width * u)
                    .overlay { EpisodeSeal(number: index + 1, status: states[index].status, width: EpisodeHill.width * u) }
                    .mpZoomSource(episodes[index].id.uuidString, in: isOn ? zoom : nil)
                    .contentShape(Rectangle())
            }
            .buttonStyle(MPPressStyle())
            .sceneHop(isOn ? landings : 0)
            .scaleEffect(scale, anchor: .bottom)
            .rotationEffect(.radians(stage.slope(x) * 1.2), anchor: .bottom)
            .sceneArrival(0.05 + 0.07 * Double(abs(away)), active: !(arrivesFlying && isOn))
            .standing(at: CGPoint(x: foot.x, y: foot.y + 4 * u))
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .opacity(hidden ? 0 : 1)
        .zIndex(-Double(abs(away)))
    }
}

/// Kapağın ortasındaki daire: okunanda onay, öbüründe sırası. Okunmayan bölüm soluktur.
private struct EpisodeSeal: View {
    let number: Int
    let status: ClassicsLibrary.EpisodeState.Status
    let width: CGFloat
    @Environment(\.pageInk) private var ink

    var body: some View {
        ZStack {
            if status == .unread {
                RoundedRectangle(cornerRadius: width * 0.08, style: .continuous).fill(ink.card.opacity(0.45))
            }
            Circle().fill(status == .finished ? MP.C.Shelves.done : MP.C.Shelves.paper)
                .frame(width: width * 0.54, height: width * 0.54)
            if status == .finished {
                MPIcon("checkmark", size: width * 0.26, weight: .bold).foregroundStyle(MP.C.Shelves.paper)
            } else {
                Text(verbatim: "\(number)").font(MP.F.displayHeavy(width * 0.34)).foregroundStyle(MP.C.Shelves.gate)
                    .dynamicTypeSize(.large)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Bölüm satırı: sırası ya da onayı, adı, özeti ve durumu. Dokununca tepede ortaya gelir.
private struct EpisodeListRow: View {
    let number: Int
    let unit: String
    let episode: ClassicTale
    let status: ClassicsLibrary.EpisodeState.Status
    let isOn: Bool
    let action: () -> Void
    @Environment(\.pageInk) private var ink

    var body: some View {
        let note = "\(episode.minutes) dk" + (status == .unread ? "" : ", \(EpisodeWords.status(status))")
        Button(action: action) {
            HStack(alignment: .top, spacing: MPSpacing.md) {
                Group {
                    if status == .finished {
                        MPIcon("checkmark", size: MP.G.md, weight: .bold).foregroundStyle(MP.C.Shelves.paper)
                    } else {
                        Text(verbatim: "\(number)").mpText(.cardTitle).foregroundStyle(ink.action)
                            .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    }
                }
                .frame(width: 36, height: 36)
                .background(status == .finished ? MP.C.Shelves.done : ink.track, in: Circle())
                VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                    Text(episode.title).mpText(.cardTitle).foregroundStyle(ink.title)
                    Text(episode.summary).mpText(.footnote).foregroundStyle(ink.muted)
                    Text(note).mpText(.footnote).fontWeight(.bold)
                        .foregroundStyle(status == .current ? ink.action : ink.muted)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(MPSpacing.md)
            .background(ink.card, in: RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous)
                    .strokeBorder(isOn ? ink.action : ink.cardEdge, lineWidth: isOn ? 2 : 1)
            }
        }
        .buttonStyle(MPPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(number). \(unit): \(episode.title), \(episode.minutes) dk, \(EpisodeWords.status(status))")
        .accessibilityHint("Tepede ortaya gelir")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
