import SwiftUI

/// Masal arama (karar: 29 Aralık 2026, Batuhan): Ragi tepede bekler, harf yazdıkça bulunan
/// kitaplar yanına gelir. Masal çıkmazsa Ragi söyler; altta raflara dönen düğme olur.
struct ClassicSearchView: View {
    @Binding var path: [GunlukRoute]

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var library = ClassicsLibrary.shared
    @State private var query = ""
    @State private var talk: SceneTalk?
    @State private var isNight = KidNight.isNight()
    @FocusState private var isFocused: Bool

    private static let scene: CGFloat = 108

    private var isEmpty: Bool { query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        let found = isEmpty ? [] : library.catalog.search(query)
        HillPaperPage(sky: .kid(MP.C.Shelves.search, isNight: isNight, scene: Self.scene),
                      sceneHeight: Self.scene, apron: 6, spacing: MPSpacing.xl,
                      bottomPadding: GunlukLayout.bottomClearance, rises: true) {
            HillPageHeader(title: "Masal ara", isNight: isNight, onBack: close)
        } scene: { stage in
            SearchHillScene(found: Array(found.prefix(2)), isSearching: !isEmpty, talk: $talk, stage: stage, isNight: isNight)
        } content: {
            SearchField(query: $query, isFocused: $isFocused)
            if isEmpty {
                GunlukSection(title: "Adını hatırlamıyorsan") {
                    ShelfHillCards(doors: ShelfDoor.layout(library.doors).wide)
                }
            } else if found.isEmpty {
                HillWords(title: "Bu adla bir masal bulamadık", note: "Başka bir kelimeyle dene ya da raflara göz at.") {
                    HillMainButton(title: "Raflara bak") {
                        app.router.searchReturnsHome = false
                        path.removeAll()
                    }
                }
            } else {
                GunlukSection(title: "\(found.count) masal") { BookGrid(items: found) }
            }
        }
        .animation(MP.M.gated(MP.M.Hill.settle), value: found.map(\.id))
        .scrollDismissesKeyboard(.immediately)
        .mpKidNight($isNight)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            guard query.isEmpty else { return }
            Task { @MainActor in isFocused = true }
        }
    }

    private func close() {
        if app.router.searchReturnsHome {
            app.router.searchReturnsHome = false
            path.removeAll()
            app.router.tab = .home
        } else if !path.isEmpty {
            path.removeLast()
        }
    }
}

private struct SearchField: View {
    @Binding var query: String
    var isFocused: FocusState<Bool>.Binding
    @Environment(\.pageInk) private var ink

    var body: some View {
        HStack(spacing: MPSpacing.md) {
            MPIcon("magnifyingglass", size: MP.G.md, weight: .semibold).foregroundStyle(ink.action)
                .accessibilityHidden(true)
            TextField("Masal ara", text: $query, prompt: Text("Bir masal adı yaz").foregroundStyle(ink.muted))
                .mpText(.cardTitle)
                .foregroundStyle(ink.title)
                .tint(ink.action)
                .focused(isFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .accessibilityLabel("Masal ara")
            if !query.isEmpty {
                Button { query = "" } label: {
                    MPIcon("xmark", size: MP.G.sm, weight: .bold).foregroundStyle(ink.muted)
                        .frame(width: MP.S.tapMin, height: MP.S.tapMin)
                        .contentShape(Rectangle())
                }
                .buttonStyle(MPPressStyle())
                .accessibilityLabel("Aramayı temizle")
            }
        }
        .padding(.leading, MPSpacing.lg)
        .padding(.trailing, MPSpacing.xs)
        .frame(minHeight: MPSize.inputHeight)
        .mpKidSurface(ink.card, edge: ink.cardEdge, radius: MPRadius.input)
    }
}

/// Ragi ve ilk iki sonuç.
private struct SearchHillScene: View {
    let found: [ClassicItem]
    let isSearching: Bool
    @Binding var talk: SceneTalk?
    let stage: RoomStage
    let isNight: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isLost: Bool { isSearching && found.isEmpty }

    var body: some View {
        let u = stage.unit, ragi = stage.at(isSearching ? 74 : 141)
        ZStack(alignment: .topLeading) {
            HillScenery(stage: stage, isNight: isNight)
            GroundShadow(width: 62 * u).position(x: ragi.x, y: ragi.y + 3 * u)
            figure(u)
                .sceneArrival(0.1)
                .standing(at: CGPoint(x: ragi.x, y: ragi.y + 5 * u))
            ForEach(Array(zip(found, [CGFloat(168), 234])), id: \.0.id) { item, x in
                SearchHillBook(item: item, x: x, stage: stage, isNight: isNight)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.1, anchor: UnitPoint(x: x / 282, y: 0.8)).combined(with: .opacity))
            }
            SceneBalloonLayer(talk: $talk, stage: stage)
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .animation(MP.M.gated(MP.M.Hill.settle), value: isSearching)
        .accessibilityHidden(true)
        .onChange(of: isLost) { _, lost in
            let foot = stage.at(104)
            talk = lost ? SceneTalk(title: "Bu adla masal yok", point: CGPoint(x: foot.x, y: foot.y - 54 * u)) : nil
        }
    }

    @ViewBuilder
    private func figure(_ u: CGFloat) -> some View {
        if isNight {
            EndingHeroFigure(hero: .ragi, height: 68 * u, mood: .asleep)
        } else {
            MascotTouch(mascot: isLost ? .surprised : .cheer, width: 78 * u)
        }
    }
}

private struct SearchHillBook: View {
    let item: ClassicItem
    let x: CGFloat
    let stage: RoomStage
    let isNight: Bool

    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var flights: BookFlights
    @State private var box = FrameBox()

    var body: some View {
        let foot = stage.at(x), u = stage.unit
        ZStack(alignment: .topLeading) {
            GroundShadow(width: 54 * u).position(x: foot.x + 2 * u, y: foot.y + 3 * u)
            Button { flights.open(item, from: box.frame, isNight: isNight, router: app.router) } label: {
                HomeBook(art: .image(item.cover, focus: item.coverFocus), width: 52 * u)
                    .contentShape(Rectangle())
                    .mpFrame(in: box)
            }
            .buttonStyle(MPPressStyle())
            .rotationEffect(.radians(stage.slope(x) * 1.2), anchor: .bottom)
            .standing(at: CGPoint(x: foot.x, y: foot.y + 5 * u))
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
    }
}
