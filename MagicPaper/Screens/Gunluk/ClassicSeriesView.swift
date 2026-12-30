import SwiftUI

/// Serinin sayfası (karar: 30 Aralık 2026, Batuhan: "make simple"): tepede sıradaki bölüm ve
/// düğmesi, altında bölümlerin listesi. Satıra dokununca o bölüm açılır; hepsi açık.
struct ClassicSeriesView: View {
    let series: ClassicSeries
    @Binding var path: [GunlukRoute]

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var library = ClassicsLibrary.shared
    @ObservedObject private var favorites = MPFavorites.shared
    private let ink = HomeInk.day
    @State private var settled: Bool

    private static let scene: CGFloat = 152
    private let episodes: [ClassicTale]

    init(series: ClassicSeries, path: Binding<[GunlukRoute]>, arrivesFlying: Bool = false) {
        self.series = series
        _path = path
        episodes = ClassicsLibrary.shared.catalog.episodes(of: series.id)
        _settled = State(initialValue: arrivesFlying)
    }

    var body: some View {
        let nextID = library.nextEpisode(of: series.id)?.id
        let next = episodes.first { $0.id == nextID } ?? episodes.first
        let saved = favorites.contains(series.id)
        HillPaperPage(sky: RoomSky(color: MP.C.Pages.tale), sceneHeight: Self.scene, apron: 10,
                      spacing: MPSpacing.xxl, bottomPadding: GunlukLayout.bottomClearance, rises: true, settled: settled) {
            HillPageHeader(title: series.title) {
                if !path.isEmpty { path.removeLast() }
            } trailing: {
                MPCircleButton(systemImage: saved ? "heart.fill" : "heart",
                               accessibilityLabel: ListemWords.action(saved)) {
                    let now = favorites.toggle(series.id)
                    if now { MPSound.play(.heart) }
                    MPHaptics.tap()
                    app.showToast(ListemWords.toast(now), symbol: now ? "heart.fill" : "minus")
                }
            }
        } scene: { stage in
            BigBookScene(book: series.id, cover: series.cover, focus: series.coverFocus, zoomID: next?.id,
                         isSaved: saved, arrivesFlying: settled, stage: stage) {
                if let next { read(next) }
            }
        } content: {
            if let next {
                let status = library.state(of: next).status
                HillWords(title: next.title) {
                    HillMainButton(title: EpisodeWords.action(status)) { read(next) }
                }
            }
            VStack(spacing: 0) {
                ForEach(Array(episodes.enumerated()), id: \.element.id) { index, episode in
                    if index > 0 { Rectangle().fill(ink.cardEdge).frame(height: MP.E.line).accessibilityHidden(true) }
                    EpisodeRow(number: index + 1, unit: series.unitName, episode: episode,
                               status: library.state(of: episode).status, isNext: episode.id == next?.id) { read(episode) }
                }
            }
            Text(series.creditLine).mpText(.footnote).foregroundStyle(ink.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func read(_ episode: ClassicTale) {
        app.readerZoomID = episode.id
        app.readClassic(episode)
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

    static func action(_ status: ClassicsLibrary.EpisodeState.Status) -> String {
        switch status {
        case .current: "Okumaya devam et"
        case .finished: "Yeniden oku"
        case .unread: "Oku"
        }
    }
}

/// Bölüm satırı: sırası ya da onayı ve adı. Dokununca bölüm açılır.
private struct EpisodeRow: View {
    let number: Int
    let unit: String
    let episode: ClassicTale
    let status: ClassicsLibrary.EpisodeState.Status
    let isNext: Bool
    let action: () -> Void
    private let ink = HomeInk.day

    var body: some View {
        Button {
            MPHaptics.tap()
            action()
        } label: {
            HStack(spacing: MPSpacing.md) {
                Group {
                    if status == .finished {
                        MPIcon("checkmark", size: MP.G.md, weight: .bold).foregroundStyle(MP.C.Shelves.paper)
                            .sceneArrival(0.35 + 0.08 * Double(number), anchor: .center)
                    } else {
                        Text(verbatim: "\(number)").mpText(.cardTitle)
                            .foregroundStyle(isNext ? MPColor.textOnAction : ink.action)
                            .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    }
                }
                .frame(width: 38, height: 38)
                .background(status == .finished ? MP.C.Shelves.done : isNext ? ink.action : ink.track, in: Circle())
                Text(episode.title).mpText(.cardTitle).foregroundStyle(isNext ? ink.action : ink.title)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.vertical, MPSpacing.sm)
            .frame(maxWidth: .infinity, minHeight: MPSize.choiceRowKid, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(number). \(unit): \(episode.title), \(episode.minutes) dk, \(EpisodeWords.status(status))")
        .accessibilityHint("Bölümü açar")
        .accessibilityAddTraits(.isButton)
    }
}
