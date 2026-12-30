import SwiftUI

/// Masalın sayfası (karar: 30 Aralık 2026, Batuhan: "make simple"): kitabın kendisi tepede,
/// altında "Oku", Dinle ve Listem. Kaydırınca masal hakkında, anlatım ve kitap bilgileri.
struct ClassicDetailView: View {
    let tale: ClassicTale
    @Binding var path: [GunlukRoute]

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var progress = ClassicProgressStore.shared
    @ObservedObject private var favorites = MPFavorites.shared
    @State private var narration: ClassicNarration = .soft
    @State private var sharing = false
    @State private var settled: Bool

    private static let scene: CGFloat = 180
    private let ink = HomeInk.day

    init(tale: ClassicTale, path: Binding<[GunlukRoute]>, arrivesFlying: Bool = false) {
        self.tale = tale
        _path = path
        _settled = State(initialValue: arrivesFlying)
    }

    var body: some View {
        HillPaperPage(sky: RoomSky(color: MP.C.Pages.tale), sceneHeight: Self.scene, apron: 10, spacing: MPSpacing.xxxl,
                      bottomPadding: GunlukLayout.bottomClearance, rises: true, settled: settled) {
            HillPageHeader(title: nil) {
                if !path.isEmpty { path.removeLast() }
            } trailing: {
                MPCircleButton(systemImage: "square.and.arrow.up", accessibilityLabel: "Paylaş") {
                    app.router.requestGate { sharing = true }
                }
            }
        } scene: { stage in
            BigBookScene(book: tale.id, cover: tale.cover, focus: tale.coverFocus, zoomID: tale.id,
                         isSaved: favorites.contains(tale.id), arrivesFlying: settled, stage: stage) { read() }
        } content: {
            VStack(spacing: MPSpacing.xl) {
                HillWords(title: tale.title) {
                    HillMainButton(title: isHalfRead ? "Okumaya devam et" : "Oku") { read() }
                }
                actions
            }
            about
            if tale.classic != nil { narrationPicker }
            facts
        }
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

    private var isHalfRead: Bool {
        guard let entry = progress.entries[tale.id] else { return false }
        return !entry.isFinished && entry.page > 0 && entry.narration == narration
    }

    // MARK: - Eylemler

    private var actions: some View {
        let saved = favorites.contains(tale.id)
        return HStack(alignment: .top, spacing: MPSpacing.xxxl) {
            RoundAction(title: "Dinle", systemImage: "speaker.wave.2") { read(listen: true) }
                .accessibilityHint("Masalı sesli okuyarak açar")
            // Uyku modu v2'de (`MPFeatures.sleepMode`).
            if MPFeatures.sleepMode {
                RoundAction(title: "Uyku modu", systemImage: "moon") {
                    app.sleepSession = MPSleepSession(title: tale.title, pages: tale.text(narration).pages,
                                                      storyID: tale.id)
                }
            }
            RoundAction(title: "Listem", systemImage: saved ? "heart.fill" : "heart") {
                let now = favorites.toggle(tale.id)
                if now { MPSound.play(.heart) }
                app.showToast(ListemWords.toast(now), symbol: now ? "heart.fill" : "minus")
            }
            .accessibilityLabel(ListemWords.action(saved))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Kitap hakkında

    private var about: some View {
        GunlukSection(title: "Masal hakkında") {
            Text(tale.summary).mpText(.body).foregroundStyle(ink.title)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var narrationPicker: some View {
        GunlukSection(title: "Anlatım") {
            VStack(alignment: .leading, spacing: MPSpacing.sm) {
                MPSegmented(options: ClassicNarration.allCases.map { ($0, $0.title) },
                            selection: Binding(get: { narration }, set: { value in
                                narration = value
                                progress.setNarration(value, for: tale.id)
                            }),
                            track: ink.track, selectedFill: ink.action,
                            selectedText: MPColor.textOnAction, text: ink.title)
                // Yaş yazılmaz: masalın kendi yaş aralığıyla (altta) çelişmesin.
                Text(narration == .soft
                     ? "Küçükler için: korkutucu sahneler çıkarıldı."
                     : "Büyükler için: \(tale.byline) metnine yakın.")
                    .mpText(.footnote).foregroundStyle(ink.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var facts: some View {
        GunlukSection(title: "Kitap bilgileri") {
            VStack(alignment: .leading, spacing: 0) {
                fact("Yaş", "\(tale.ageMin)-\(tale.ageMax)")
                fact("Süre", "\(tale.minutes) dakika")
                fact("Kaynak", tale.origin == .orijinal ? "MagicPaper Originals" : tale.byline)
                Text((try? AttributedString(markdown: tale.creditLine)) ?? AttributedString(tale.creditLine))
                    .mpText(.footnote).foregroundStyle(ink.muted).tint(ink.action)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, MPSpacing.lg)
                if let logo = tale.partnerLogo {
                    Image(logo).resizable().scaledToFit()
                        .frame(height: MP.S.tapMin)
                        .padding(.top, MPSpacing.md)
                        .accessibilityLabel(tale.byline)
                }
            }
        }
    }

    private func fact(_ name: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            // Büyük yazıda değer adın altına iner.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: MPSpacing.md) {
                    Text(LocalizedStringKey(name)).foregroundStyle(ink.muted).fixedSize()
                    Spacer(minLength: MPSpacing.md)
                    Text(value).fontWeight(.bold).foregroundStyle(ink.title).fixedSize()
                }
                VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                    Text(LocalizedStringKey(name)).foregroundStyle(ink.muted)
                    Text(value).fontWeight(.bold).foregroundStyle(ink.title)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .mpText(.body)
            .padding(.vertical, MPSpacing.md)
            Rectangle().fill(ink.cardEdge).frame(height: MP.E.line).accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Ana düğmenin altındaki sessiz eylem: yuvarlak düğme, altında adı.
private struct RoundAction: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    @State private var hops = 0

    var body: some View {
        Button {
            MPHaptics.tap()
            hops += 1
            action()
        } label: {
            VStack(spacing: MPSpacing.sm) {
                MPIcon(systemImage, size: MP.G.lg, weight: .semibold).foregroundStyle(HomeInk.day.action)
                    .frame(width: MPSize.minTouchHero, height: MPSize.minTouchHero)
                    .background(MPColor.actionSoft, in: Circle())
                    .sceneHop(hops)
                Text(LocalizedStringKey(title)).mpText(.supporting).fontWeight(.bold)
                    .foregroundStyle(HomeInk.day.title)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(minWidth: MPSize.minTouchHero)
            .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .accessibilityLabel(LocalizedStringKey(title))
    }
}

/// Tepede tek kitap: masalın ve serinin sayfası. Raftan uçan kitap buraya konar; dokununca
/// okuyucu ondan büyür. Listeye eklenince zıplar ve bir işaret alır.
struct BigBookScene: View {
    /// Masalın ya da serinin kimliği: uçan kitap bununla eşleşir.
    let book: UUID
    let cover: String
    let focus: ClassicFocus
    /// Okuyucunun açacağı masal.
    let zoomID: UUID?
    let isSaved: Bool
    /// Kitap uçarak geldi: yerinde büyümez, konar.
    let arrivesFlying: Bool
    let stage: RoomStage
    let onRead: () -> Void

    @EnvironmentObject private var flights: BookFlights
    @Environment(\.mpReaderZoom) private var zoom
    @State private var landings = 0

    var body: some View {
        // Kitap sahnenin boyuna göre: tepesi başlığın hemen altında.
        let u = stage.unit, width = (stage.scene - 4) / MPBookCover.aspect * u
        let foot = stage.at(141)
        let flying = flights.isFlying(book)
        ZStack(alignment: .topLeading) {
            BookLanding(book: book, width: width)
                .standing(at: CGPoint(x: foot.x, y: foot.y + 6 * u))
            GroundShadow(width: width + 4 * u).position(x: foot.x + 4 * u, y: foot.y + 5 * u)
                .opacity(flying ? 0.4 : 1)
            Button {
                MPHaptics.tap()
                onRead()
            } label: {
                HomeBook(art: .image(cover, focus: focus), width: width)
                    .overlay(alignment: .topTrailing) {
                        if isSaved { SavedBadge(size: 34 * u).offset(x: 10 * u, y: -8 * u) }
                    }
                    .animation(MP.M.gated(MP.M.Hill.jelly), value: isSaved)
                    .mpZoomSource(zoomID?.uuidString ?? "", in: zoomID == nil ? nil : zoom)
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

/// Kitabın üstündeki yeşil işaret: listemde.
private struct SavedBadge: View {
    let size: CGFloat

    var body: some View {
        Circle().fill(MP.C.Shelves.done)
            .overlay(Circle().strokeBorder(MP.C.Shelves.paper, lineWidth: size * 0.09))
            .overlay {
                MPIcon("heart.fill", size: size * 0.46, weight: .bold).foregroundStyle(MP.C.Shelves.paper)
            }
            .frame(width: size, height: size)
            .transition(.scale(scale: 0.1).combined(with: .opacity))
            .accessibilityHidden(true)
    }
}
