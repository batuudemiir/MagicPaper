import SwiftUI

/// Günlük · Klasik detay (`KlasikDetay`).
///
/// Kremle eriyen boyalı üst görsel, başlık, "Okumaya başla", dört eylem
/// (Dinle · Uyku modu · Listem; "Kahramanı ben" motor desteğine kadar gizli),
/// özet, anlatım seçimi, Benzerleri ve kaynak satırı.
struct ClassicDetailView: View {
    let tale: ClassicTale
    @Binding var path: [GunlukRoute]

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var app: MPAppState
    @Environment(\.mpReaderZoom) private var zoom
    @ObservedObject private var library = ClassicsLibrary.shared
    @ObservedObject private var progress = ClassicProgressStore.shared
    @ObservedObject private var favorites = MPFavorites.shared
    @State private var narration: ClassicNarration = .soft
    @State private var sharing = false
    /// Boyalı sahne saat çubuğunun altından çıktı mı.
    @State private var pastScene = false

    private let artHeight: CGFloat = 470

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: MPSpacing.xxl) {
                art.mpZoomSource(tale.id.uuidString, in: zoom)
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: MPSpacing.sm) {
                        Text(tale.title).mpText(.cover)
                            .foregroundStyle(MPColor.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                        Text(tale.fullMeta).mpText(.supporting)
                            .foregroundStyle(MPColor.textSecondary)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, MPSpacing.screenH)
                }

                // Ana sayfanın dili: düz mor düğme, bölümleri boşluk ayırır, pastel
                // tonlar yalnızca dokunulan kutularda.
                VStack(spacing: MPSpacing.xxxl) {
                    GunlukPrimaryButton(title: startTitle, systemImage: "play") {
                        app.readerZoomID = tale.id
                        app.readClassic(tale)
                    }
                    .padding(.top, -MPSpacing.sm)

                    GunlukSection(title: "Bu masalla") {
                        actions
                    }

                    GunlukSection(title: "Masal hakkında") {
                        VStack(alignment: .leading, spacing: MPSpacing.lg) {
                            Text(tale.summary).mpText(.body).foregroundStyle(MPColor.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                            if tale.classic != nil { narrationPicker }
                            Text((try? AttributedString(markdown: tale.creditLine)) ?? AttributedString(tale.creditLine))
                                .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            if let logo = tale.partnerLogo {
                                Image(logo).resizable().scaledToFit()
                                    .frame(height: MP.S.tapMin)
                                    .accessibilityLabel(tale.byline)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    similar
                }
                .padding(.horizontal, MPSpacing.screenH)
            }
            .padding(.bottom, GunlukLayout.bottomClearance)
        }
        .ignoresSafeArea(edges: .top)
        .overlay(alignment: .top) { MPStatusBarBackdrop(visible: pastScene) }
        .background(MPColor.backgroundSurface.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { narration = progress.narration(for: tale.id) }
        .sheet(isPresented: $sharing) {
            ShareSheet(items: ["Bu akşam MagicPaper'da \"\(tale.title)\" masalını okuduk."])
        }
    }

    /// Yarım kaldıysa "Devam et".
    private var startTitle: String {
        guard let entry = progress.entries[tale.id], !entry.isFinished, entry.page > 0,
              entry.narration == narration else { return "Okumaya başla" }
        return "Kaldığın yerden devam et"
    }

    // MARK: - Üst görsel

    /// Vitrinle aynı sahne: tam genişlik boyalı görsel, altta karartma ve
    /// masalın adı, altta sayfanın kâğıt kenarı (`MPArtHero`).
    private var art: some View {
        MPArtHero(height: artHeight) {
            ClassicCoverImage(asset: tale.cover, focus: tale.coverFocus, seed: tale.title, onStage: true)
                .frame(height: artHeight)
                .frame(maxWidth: .infinity)
        } content: {
            if !dynamicTypeSize.isAccessibilitySize {
                Text(tale.title).mpText(.cover).foregroundStyle(MP.C.textOnArt)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(tale.fullMeta).mpText(.supporting).foregroundStyle(MP.C.textOnArtMuted)
            }
        }
        .lineLimit(3)
        .minimumScaleFactor(0.6)
        .frame(height: artHeight)
        .overlay(alignment: .top) {
            HStack {
                GunlukStageButton(systemImage: "chevron.left", label: "Geri") {
                    if !path.isEmpty { path.removeLast() }
                }
                Spacer()
                GunlukStageButton(systemImage: "square.and.arrow.up", label: "Paylaş") {
                    app.router.requestGate { sharing = true }
                }
            }
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.top, MPSize.minTouchKid)
        }
        .mpMirrorAbove(height: artHeight) {
            ClassicCoverImage(asset: tale.cover, focus: tale.coverFocus, seed: tale.title, onStage: true)
        }
        .mpTracksScene($pastScene)
    }

    // MARK: - Eylemler

    /// Ana sayfadaki mod kartları gibi: pastel kutu, beyaz kare içinde simge.
    private var actions: some View {
        let saved = favorites.contains(tale.id)
        return HStack(spacing: MPSpacing.sm) {
            HomeModeTile(title: "Dinle", systemImage: "speaker.wave.2", tone: .lav) {
                MPHaptics.tap()
                app.readerZoomID = tale.id
                app.readClassic(tale, listen: true)
            }
            .accessibilityHint("Masalı sesli okuyarak açar")
            // Uyku modu v2'de (`MPFeatures.sleepMode`).
            if MPFeatures.sleepMode {
                HomeModeTile(title: "Uyku modu", systemImage: "moon", tone: .sky) {
                    MPHaptics.tap()
                    app.sleepSession = MPSleepSession(title: tale.title, pages: tale.text(narration).pages,
                                                      storyID: tale.id)
                }
            }
            HomeModeTile(title: saved ? "Listemde" : "Listeme ekle", systemImage: saved ? "checkmark" : "plus",
                         tone: .peach) {
                let now = favorites.toggle(tale.id)
                MPHaptics.tap()
                app.showToast(now ? "Listene eklendi" : "Listenden çıkarıldı", symbol: now ? "checkmark" : "minus")
            }
        }
    }

    // MARK: - Anlatım

    private var narrationPicker: some View {
        VStack(alignment: .leading, spacing: MPSpacing.sm) {
            Text("Anlatım").mpText(.eyebrow).foregroundStyle(MPColor.textSecondary)
            MPSegmented(options: ClassicNarration.allCases.map { ($0, $0.title) },
                        selection: Binding(get: { narration }, set: { value in
                            narration = value
                            progress.setNarration(value, for: tale.id)
                        }),
                        track: MPColor.backgroundSunken)
            // Yaş yazılmaz: masalın kendi yaş aralığıyla (üstte) çelişmesin.
            Text(narration == .soft
                 ? "Küçükler için: korkutucu sahneler çıkarıldı."
                 : "Büyükler için: \(tale.byline) metnine yakın.")
                .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Benzerleri

    @ViewBuilder
    private var similar: some View {
        let items = library.catalog.similar(to: tale)
        if !items.isEmpty {
            GunlukSection(title: "Benzerleri") {
                GunlukRow {
                    ForEach(items) { item in
                        ClassicShelfCard(item: item, width: 120, height: 166) {
                            switch item {
                            case .tale(let t): path.append(.tale(t.id))
                            case .series(let s, _): path.append(.series(s.id))
                            }
                        }
                    }
                }
            }
        }
    }
}
