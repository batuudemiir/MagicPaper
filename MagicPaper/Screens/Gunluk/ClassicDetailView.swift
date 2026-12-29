import SwiftUI

/// Masalın sayfası (karar: 29 Aralık 2026, Batuhan): kitabın kendisi tepede durur, arkasında
/// geldiği rafın işareti. Altında "Okumaya başla", Dinle ve liste, özet, anlatım seçimi ve
/// aynı rafın öbür masalları.
struct ClassicDetailView: View {
    let tale: ClassicTale
    @Binding var path: [GunlukRoute]
    /// Masalın rafı; sayfa açılırken bir kez seçilir.
    @State private var shelf: ClassicShelf

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var library = ClassicsLibrary.shared
    @ObservedObject private var progress = ClassicProgressStore.shared
    @ObservedObject private var favorites = MPFavorites.shared
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var narration: ClassicNarration = .soft
    @State private var sharing = false
    @State private var isNight = KidNight.isNight()
    @State private var settled: Bool

    private static let scene: CGFloat = 164

    init(tale: ClassicTale, path: Binding<[GunlukRoute]>, arrivesFlying: Bool = false) {
        self.tale = tale
        _path = path
        _shelf = State(initialValue: TaleShelf.of(tale, path: path.wrappedValue) { shelf in
            ClassicsLibrary.shared.items(in: shelf).map(\.id)
        })
        _settled = State(initialValue: arrivesFlying)
    }

    private var ink: HomeInk { HomeInk(isNight: isNight) }

    var body: some View {
        HillPaperPage(sky: .kid(ShelfMark(shelf).sky, isNight: isNight, scene: Self.scene),
                      sceneHeight: Self.scene, apron: 10, spacing: MPSpacing.xxxl,
                      bottomPadding: GunlukLayout.bottomClearance, rises: true, settled: settled) {
            HillPageHeader(title: nil, isNight: isNight) {
                if !path.isEmpty { path.removeLast() }
            } trailing: {
                MPCircleButton(systemImage: "square.and.arrow.up", accessibilityLabel: "Paylaş") {
                    app.router.requestGate { sharing = true }
                }
            }
        } scene: { stage in
            TaleHillScene(tale: tale, shelf: shelf, isSaved: favorites.contains(tale.id), arrivesFlying: settled,
                          stage: stage, isNight: isNight) { read() }
        } content: {
            VStack(spacing: MPSpacing.lg) {
                HillWords(title: tale.title, note: tale.fullMeta) {
                    HillMainButton(title: startTitle) { read() }
                }
                actions
            }
            about
            if tale.classic != nil { narrationPicker }
            sameShelf
            Text((try? AttributedString(markdown: tale.creditLine)) ?? AttributedString(tale.creditLine))
                .mpText(.footnote).foregroundStyle(ink.muted).tint(ink.action)
                .fixedSize(horizontal: false, vertical: true)
            if let logo = tale.partnerLogo {
                Image(logo).resizable().scaledToFit()
                    .frame(height: MP.S.tapMin)
                    .accessibilityLabel(tale.byline)
            }
        }
        .mpKidNight($isNight)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { narration = progress.narration(for: tale.id) }
        .sheet(isPresented: $sharing) {
            ShareSheet(items: ["Bu akşam MagicPaper'da \"\(tale.title)\" masalını okuduk."])
        }
    }

    private func read(listen: Bool = false) {
        app.readerZoomID = tale.id
        app.readClassic(tale, listen: listen)
    }

    /// Yarım kaldıysa "Kaldığın yerden devam et".
    private var startTitle: String {
        guard let entry = progress.entries[tale.id], !entry.isFinished, entry.page > 0,
              entry.narration == narration else { return "Okumaya başla" }
        return "Kaldığın yerden devam et"
    }

    // MARK: - Eylemler

    private var actions: some View {
        let saved = favorites.contains(tale.id)
        let row = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: MPSpacing.md))
                                               : AnyLayout(HStackLayout(spacing: MPSpacing.md))
        return row {
            TaleActionButton(title: "Dinle", systemImage: "speaker.wave.2") { read(listen: true) }
                .accessibilityHint("Masalı sesli okuyarak açar")
            // Uyku modu v2'de (`MPFeatures.sleepMode`).
            if MPFeatures.sleepMode {
                TaleActionButton(title: "Uyku modu", systemImage: "moon") {
                    app.sleepSession = MPSleepSession(title: tale.title, pages: tale.text(narration).pages,
                                                      storyID: tale.id)
                }
            }
            TaleActionButton(title: saved ? "Listemde" : "Listeme ekle", systemImage: saved ? "checkmark" : "plus") {
                let now = favorites.toggle(tale.id)
                app.showToast(now ? "Listene eklendi" : "Listenden çıkarıldı", symbol: now ? "checkmark" : "minus")
            }
        }
        .frame(maxWidth: 420)
    }

    private var about: some View {
        GunlukSection(title: "Masal hakkında") {
            Text(tale.summary).mpText(.body).foregroundStyle(ink.title)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Anlatım

    private var narrationPicker: some View {
        GunlukSection(title: "Anlatım") {
            VStack(alignment: .leading, spacing: MPSpacing.sm) {
                MPSegmented(options: ClassicNarration.allCases.map { ($0, $0.title) },
                            selection: Binding(get: { narration }, set: { value in
                                narration = value
                                progress.setNarration(value, for: tale.id)
                            }),
                            track: ink.track, selectedFill: ink.action,
                            selectedText: isNight ? MP.C.Meadow.ink : MPColor.textOnAction, text: ink.title)
                // Yaş yazılmaz: masalın kendi yaş aralığıyla (üstte) çelişmesin.
                Text(narration == .soft
                     ? "Küçükler için: korkutucu sahneler çıkarıldı."
                     : "Büyükler için: \(tale.byline) metnine yakın.")
                    .mpText(.footnote).foregroundStyle(ink.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Aynı raftan

    @ViewBuilder
    private var sameShelf: some View {
        let pending = Set(library.catalog.file.pendingCovers)
        let others = library.items(in: shelf).filter { $0.id != tale.id && $0.id != tale.seriesID }
        // Çizilmiş kapaklar önde.
        let items = (others.filter { !pending.contains($0.cover) } + others.filter { pending.contains($0.cover) }).prefix(8)
        if !items.isEmpty {
            GunlukSection(title: shelf.title, action: openShelf, titleArt: shelf.titleArt) {
                GunlukRow {
                    ForEach(Array(items)) { ShelfBookCard(item: $0, width: 120, height: 166) }
                }
            }
        }
    }

    /// Raftan geldiyse o rafa döner, yoksa rafı açar.
    private func openShelf() {
        if path.dropLast().last == .shelf(shelf) { path.removeLast() } else { path.append(.shelf(shelf)) }
    }
}

/// Masalın hangi rafın masalı olarak göründüğü.
enum TaleShelf {
    /// Çocuk bir raftan geldiyse o raf (masal gerçekten oradaysa), yoksa masalın ilk rafı.
    static func of(_ tale: ClassicTale, path: [GunlukRoute], items: (ClassicShelf) -> [UUID]) -> ClassicShelf {
        for case .shelf(let shelf?) in path.reversed() where items(shelf).contains(tale.id) { return shelf }
        if tale.origin == .orijinal { return .orijinal }
        return tale.shelves.first ?? .klasikler
    }
}

/// "Dinle" ve "Listeme ekle": yan yana, ana düğmeden sessiz.
struct TaleActionButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void
    @Environment(\.pageInk) private var ink

    var body: some View {
        Button {
            MPHaptics.tap()
            action()
        } label: {
            HStack(spacing: MPSpacing.sm) {
                MPIcon(systemImage, size: MP.G.md, weight: .semibold).accessibilityHidden(true)
                Text(LocalizedStringKey(title)).mpText(.supporting).fontWeight(.bold)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(ink.action)
            .padding(.horizontal, MPSpacing.md)
            .padding(.vertical, MPSpacing.sm)
            .frame(maxWidth: .infinity, minHeight: MPSize.minTouchKid)
            .mpKidSurface(ink.card, edge: ink.cardEdge, radius: MPRadius.input)
        }
        .buttonStyle(MPPressStyle())
        .accessibilityLabel(LocalizedStringKey(title))
    }
}

/// Masalın tepesi: ortada kitabı, solunda rafın işareti. Listeye eklenince kitaba bir işaret konar.
private struct TaleHillScene: View {
    let tale: ClassicTale
    let shelf: ClassicShelf
    let isSaved: Bool
    /// Kitap uçarak geldi: yerinde büyümez, konar.
    let arrivesFlying: Bool
    let stage: RoomStage
    let isNight: Bool
    let onRead: () -> Void

    @EnvironmentObject private var flights: BookFlights
    @Environment(\.mpReaderZoom) private var zoom
    @State private var landings = 0

    private static let width: CGFloat = 112

    var body: some View {
        let u = stage.unit, foot = stage.at(150)
        let flying = flights.isFlying(tale.id)
        ZStack(alignment: .topLeading) {
            HillScenery(stage: stage, isNight: isNight, trees: [.init(x: 266, scale: 0.95, leaf: 1)], moonY: 40)
            SceneShelfMark(shelf: shelf, stage: stage, x: 46, scale: 0.64, isNight: isNight)
            BookLanding(book: tale.id, width: Self.width * u)
                .standing(at: CGPoint(x: foot.x, y: foot.y + 6 * u))
            GroundShadow(width: 116 * u).position(x: foot.x + 4 * u, y: foot.y + 5 * u)
                .opacity(flying ? 0.4 : 1)
            Button {
                MPHaptics.tap()
                onRead()
            } label: {
                HomeBook(art: .image(tale.cover, focus: tale.coverFocus), width: Self.width * u)
                    .overlay(alignment: .topTrailing) {
                        if isSaved { SavedBadge(size: 34 * u).offset(x: 10 * u, y: -8 * u) }
                    }
                    .animation(MP.M.gated(MP.M.Hill.jelly), value: isSaved)
                    .mpZoomSource(tale.id.uuidString, in: zoom)
                    .contentShape(Rectangle())
            }
            .buttonStyle(MPPressStyle())
            .sceneHop(landings)
            .sceneArrival(0.05, active: !arrivesFlying)
            .standing(at: CGPoint(x: foot.x, y: foot.y + 6 * u))
            .opacity(flying ? 0 : 1)
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .accessibilityHidden(true)
        .onChange(of: flying) { was, now in if was && !now { landings += 1 } }
        .onChange(of: isSaved) { _, saved in if saved { landings += 1 } }
    }
}

/// Kitabın üstündeki yeşil onay: listede, okundu.
struct SavedBadge: View {
    let size: CGFloat

    var body: some View {
        Circle().fill(MP.C.Shelves.done)
            .overlay(Circle().strokeBorder(MP.C.Shelves.paper, lineWidth: size * 0.09))
            .overlay {
                MPIcon("checkmark", size: size * 0.46, weight: .bold).foregroundStyle(MP.C.Shelves.paper)
            }
            .frame(width: size, height: size)
            .transition(.scale(scale: 0.1).combined(with: .opacity))
            .accessibilityHidden(true)
    }
}
