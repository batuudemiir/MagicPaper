import SwiftUI

/// Raf sayfası (karar: 29 Aralık 2026, Batuhan): tepede rafın işareti, "Bana bir masal seç",
/// rafı daraltan çipler ve iki sütunlu kapaklar.
struct GunlukShelfView: View {
    /// `nil`: bütün masallar.
    let shelf: ClassicShelf?
    @Binding var path: [GunlukRoute]

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var library = ClassicsLibrary.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var filter = ShelfFilter.all
    @State private var pick: ClassicItem?
    @State private var seen: [UUID] = []
    @State private var isNight = KidNight.isNight()
    @State private var scroll = HillScroll()
    @Namespace private var chipPillow

    private static let scene: CGFloat = 144

    var body: some View {
        let all = library.items(in: shelf)
        let items = all.filter { filter.matches($0, isVoiced: { MPStudioNarration.exists($0) }) }
        HillPaperPage(sky: .kid(ShelfMark(shelf).sky, isNight: isNight, scene: Self.scene),
                      sceneHeight: Self.scene, apron: 8, spacing: MPSpacing.xxl,
                      bottomPadding: GunlukLayout.bottomClearance, rises: true, scroll: scroll) {
            HillPageHeader(title: shelf?.title ?? "Bütün masallar", isNight: isNight) {
                if !path.isEmpty { path.removeLast() }
            }
        } scene: { stage in
            ShelfHillScene(shelf: shelf, pick: pick, picks: seen.count, stage: stage, isNight: isNight)
        } content: {
            words(all)
            shelfList(all, items: items)
        }
        .mpKidNight($isNight)
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: - Sahnenin altı

    @ViewBuilder
    private func words(_ all: [ClassicItem]) -> some View {
        if let pick {
            HillWords(eyebrow: "Senin için bu çıktı", title: pick.title, note: pick.meta) {
                VStack(spacing: MPSpacing.xs) {
                    switch pick {
                    case .tale(let tale):
                        HillMainButton(title: "Masalı oku") {
                            app.readerZoomID = tale.id
                            app.readClassic(tale)
                        }
                    case .series(let series, _):
                        HillMainButton(title: "Seriyi aç") { path.append(.series(series.id)) }
                    }
                    HillTextButton(title: "Başka bir tane seç") { choose(from: all) }
                }
            }
        } else if all.isEmpty {
            HillWords(title: "Bu rafta henüz masal yok", note: "Yeni masallar yolda.")
        } else {
            HillWords(title: shelf?.subtitle ?? "Hepsi bir arada") {
                if all.count > 1 {
                    HillMainButton(title: "Bana bir masal seç") { choose(from: all) }
                }
            }
        }
    }

    /// Seçili süzgecin içinden seçer.
    private func choose(from all: [ClassicItem]) {
        let pool = all.filter { filter.matches($0, isVoiced: { MPStudioNarration.exists($0) }) }
        guard let next = ShelfPicker.pick(from: pool, seen: seen, age: library.age,
                                          read: ClassicProgressStore.shared.finishedIDs,
                                          pending: Set(library.catalog.file.pendingCovers)) else { return }
        if !isNight { MPSound.play(.twinkle) }
        withAnimation(MP.M.gated(MP.M.Hill.settle)) {
            pick = next
            seen.append(next.id)
        }
        scroll.go()
        AccessibilityNotification.Announcement("Senin için bu çıktı: \(next.title)").post()
    }

    // MARK: - Liste

    /// Boyalı kapaklar önde; günlük akışın çizimi bekleyen uyku masalları sonda.
    private var originals: [ClassicsLibrary.Original] {
        shelf == .uyku && filter == .all ? library.originals(in: .uyku) : []
    }

    private func shelfList(_ all: [ClassicItem], items: [ClassicItem]) -> some View {
        VStack(alignment: .leading, spacing: MPSpacing.xl) {
            let options = ShelfFilter.options(for: all, isVoiced: { MPStudioNarration.exists($0) })
            if !options.isEmpty {
                GunlukRow(spacing: MPSpacing.sm) {
                    ForEach(options, id: \.self) { option in
                        GunlukChip(title: option.title, isSelected: filter == option, pillow: chipPillow) { select(option) }
                    }
                }
            }
            if !items.isEmpty || !originals.isEmpty {
                GunlukSection(title: "\(items.count + originals.count) \(shelf == .seriler ? "seri" : "masal")") {
                    BookGrid(items: items, originals: originals)
                }
            }
        }
    }

    /// Uymayan masallar çekilir, kalanlar yerine kayar.
    private func select(_ next: ShelfFilter) {
        guard next != filter else { return }
        MPHaptics.selection()
        withAnimation(reduceMotion ? MP.M.easeOut : MP.M.spring) { filter = next }
    }
}

/// İki sütun kapak; raf ve arama aynısını kullanır.
struct BookGrid: View {
    let items: [ClassicItem]
    var originals: [ClassicsLibrary.Original] = []

    @EnvironmentObject private var app: MPAppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var width: CGFloat = 0

    private static let gap: CGFloat = 14

    var body: some View {
        let card = max(((width - Self.gap) / 2).rounded(.down), 96)
        let height = (card * 4 / 3).rounded()
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Self.gap, alignment: .topLeading), count: 2),
                  alignment: .leading, spacing: MPSpacing.xl) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                ShelfBookCard(item: item, width: card, height: height)
                    .mpArrival(index, once: "gunlukShelf")
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.8).combined(with: .opacity))
            }
            ForEach(originals) { original in
                ClassicShelfCard(title: original.story.title, meta: original.meta, cover: original.cover.cover,
                                 focus: original.cover.coverFocus, width: card, height: height) {
                    app.readOriginal(original.story)
                }
            }
        }
        .padding(.bottom, MP.E.widthLG)
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}
