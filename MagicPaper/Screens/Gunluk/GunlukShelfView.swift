import SwiftUI

/// Günlük · Kategori rafı (`GunlukRaf`) ve arama.
///
/// Başlık, alt başlık, çipler (Hepsi · Seriler · 5 dakika · Sesli) ve iki
/// sütunlu kapak ızgarası. Kategoriler'den gelindiyse yaş bandı çipi de var.
struct GunlukShelfView: View {
    let shelf: ClassicShelf?
    var ageBand: MPAgeRange? = nil
    var startsSearching = false
    @Binding var path: [GunlukRoute]

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var library = ClassicsLibrary.shared
    @State private var narrow: Narrow = .all
    @State private var query = ""
    @State private var band: MPAgeRange?
    @FocusState private var searchFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var chipPillow
    /// Arama kutusu sayfa açılınca büyütecin yerinden uzar.
    @State private var searchOpen = false

    enum Narrow: Hashable { case all, series, short, voiced }

    init(shelf: ClassicShelf?, ageBand: MPAgeRange? = nil, startsSearching: Bool = false,
         path: Binding<[GunlukRoute]>) {
        self.shelf = shelf
        self.ageBand = ageBand
        self.startsSearching = startsSearching
        _path = path
        _band = State(initialValue: ageBand)
    }

    private var title: String {
        if startsSearching { return "Masal ara" }
        return shelf?.title ?? "Bütün masallar"
    }

    private var subtitle: String {
        if startsSearching { return "Adını hatırladığın masalı bul" }
        return shelf?.subtitle ?? "Bütün masallar"
    }

    private var items: [ClassicItem] {
        var items = startsSearching ? library.catalog.search(query) : library.items(in: shelf, ageBand: band)
        if startsSearching, let band {
            items = items.filter { $0.ageMin <= band.band.upperBound && $0.ageMax >= band.band.lowerBound }
        }
        switch narrow {
        case .all: return items
        case .series: return items.filter { if case .series = $0 { return true } else { return false } }
        case .short: return items.filter { if case .tale(let t) = $0 { return t.minutes <= 5 } else { return false } }
        case .voiced: return items.filter { if case .tale(let t) = $0 { return MPStudioNarration.exists(t.id) } else { return false } }
        }
    }

    private var originals: [ClassicsLibrary.Original] {
        guard shelf == .uyku, narrow == .all, !startsSearching else { return [] }
        return library.originals(in: .uyku)
    }

    var body: some View {
        GeometryReader { geo in
            // Izgara rafın kartının içinde: iki sütun, kart iç boşluğu kadar içeride.
            let cardWidth = max((geo.size.width - MPSpacing.screenH * 2 - 14) / 2, 96)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: MPSpacing.xxl) {
                    VStack(alignment: .leading, spacing: MPSpacing.lg) {
                        HStack(spacing: MPSpacing.md) {
                            GunlukStageButton(systemImage: "chevron.left", label: "Geri") {
                                if startsSearching && app.router.searchReturnsHome {
                                    app.router.searchReturnsHome = false
                                    path.removeAll()
                                    app.router.tab = .home
                                } else if !path.isEmpty { path.removeLast() }
                            }
                            if let shelf {
                                MPIcon(shelf.symbol, size: MP.G.md, weight: .semibold)
                                    .foregroundStyle(shelf.tone.deep)
                                    .frame(width: MPSize.circleButton, height: MPSize.circleButton)
                                    .background(shelf.tone.soft, in: RoundedRectangle(cornerRadius: MPRadius.md,
                                                                                       style: .continuous))
                                    .accessibilityHidden(true)
                            }
                        }
                        .padding(.top, MPSpacing.sm)

                        VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                            Text(title).mpText(.cover).foregroundStyle(MPColor.textPrimary)
                                .accessibilityAddTraits(.isHeader)
                            Text(subtitle).mpText(.body).foregroundStyle(MPColor.textSecondary)
                        }

                        if startsSearching {
                            // Yer baştan ayrılır; kutu içinde sağdan sola uzar.
                            searchField.hidden().accessibilityHidden(true)
                                .overlay {
                                    if searchOpen {
                                        searchField.transition(reduceMotion ? .opacity : .mpSearchGrow)
                                    }
                                }
                        }

                        GunlukRow(spacing: MPSpacing.sm) {
                            if let current = band {
                                GunlukChip(title: current.title, isSelected: true, trailingIcon: "xmark") { band = nil }
                                    .accessibilityLabel("\(current.title) süzgecini kaldır")
                            }
                            GunlukChip(title: "Hepsi", isSelected: narrow == .all, pillow: chipPillow) { select(.all) }
                            if shelf != .seriler {
                                GunlukChip(title: "Seriler", isSelected: narrow == .series, pillow: chipPillow) { select(.series) }
                            }
                            if shelf != .besDakika {
                                GunlukChip(title: "5 dakika", isSelected: narrow == .short, pillow: chipPillow) { select(.short) }
                            }
                            // "Sesli": stüdyo seslendirmesi olan masal varsa görünür.
                            if !library.items(in: .sesli).isEmpty {
                                GunlukChip(title: "Sesli", isSelected: narrow == .voiced, pillow: chipPillow) { select(.voiced) }
                            }
                        }
                    }

                    results(cardWidth: cardWidth)
                }
                .padding(.horizontal, MPSpacing.screenH)
                .padding(.bottom, GunlukLayout.bottomClearance)
            }
        }
        .background(MPColor.backgroundSurface.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            guard startsSearching, !searchOpen else { return }
            withAnimation(reduceMotion ? MP.M.easeOut : MP.M.spring) { searchOpen = true }
            // Kutu yerine gelince klavye açılır.
            Task { @MainActor in searchFocused = true }
        }
    }

    /// Uymayan masallar çekilir, kalanlar yerine kayar.
    private func select(_ next: Narrow) {
        guard next != narrow else { return }
        MPHaptics.selection()
        withAnimation(reduceMotion ? MP.M.easeOut : MP.M.spring) { narrow = next }
    }

    /// Ana sayfa dilinde arama alanı: beyaz, lavanta kenar, sert alt kenar.
    private var searchField: some View {
        HStack(spacing: MPSpacing.md - 2) {
            MPIcon("magnifyingglass", size: MP.G.md, weight: .semibold).foregroundStyle(MPColor.actionPrimary)
                .accessibilityHidden(true)
            TextField("Masal ara", text: $query)
                .mpText(.cardTitle)
                .foregroundStyle(MPColor.textPrimary)
                .focused($searchFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .accessibilityLabel("Masal ara")
            if !query.isEmpty {
                Button { query = "" } label: {
                    MPIcon("xmark", size: MP.G.sm, weight: .bold).foregroundStyle(MPColor.textSecondary)
                        .frame(width: MPSize.minTouchParent, height: MPSize.minTouchParent)
                }
                .buttonStyle(MPPressStyle())
                .accessibilityLabel("Aramayı temizle")
            }
        }
        .padding(.leading, MPSpacing.lg)
        .padding(.trailing, MPSpacing.xs)
        .frame(minHeight: MPSize.inputHeight)
        .mpKidSurface(MPColor.backgroundSurface, edge: MPWorldTone.lav.edge, radius: MPRadius.input)
    }

    private var count: Int { items.count + originals.count }

    /// Sonuçlar, başlığı sayı: "12 masal".
    @ViewBuilder
    private func results(cardWidth: CGFloat) -> some View {
        let height = (cardWidth * 4 / 3).rounded()
        let columns = [GridItem(.fixed(cardWidth), spacing: 14, alignment: .top),
                       GridItem(.fixed(cardWidth), spacing: 14, alignment: .top)]
        if count == 0 {
            emptyState
        } else {
            GunlukSection(title: "\(count) masal") {
                LazyVGrid(columns: columns, alignment: .leading, spacing: MPSpacing.xl) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        ClassicShelfCard(item: item, width: cardWidth, height: height) {
                            switch item {
                            case .tale(let tale): path.append(.tale(tale.id))
                            case .series(let series, _): path.append(.series(series.id))
                            }
                        }
                        .mpArrival(index, once: "gunlukShelf")
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.8).combined(with: .opacity))
                    }
                    ForEach(originals) { original in
                        ClassicShelfCard(title: original.story.title, meta: original.meta, cover: original.cover.cover,
                                         focus: original.cover.coverFocus, width: cardWidth, height: height) {
                            app.readOriginal(original.story)
                        }
                    }
                }
                .padding(.bottom, MP.E.widthLG)
            }
        }
    }

    /// Sonuç yok: suçlamayan, sakin bir cümle ve düşünceli Ragi (ekranda tek maskot).
    private var emptyState: some View {
        MPStateView(mascot: .thinking,
                    title: startsSearching && !query.isEmpty ? "Bu adla bir masal bulamadık" : "Bu rafta henüz masal yok",
                    message: startsSearching ? "Başka bir kelimeyle dene ya da raflara göz at." : "Yeni masallar yolda.") {
            // Süzgeç seçiliyken boş sonuç: tek dokunuşla bütün masallara dön
            // (9 Aralık incelemesi).
            if narrow != .all {
                MPButton(title: "Bütün masalları göster", kind: .secondary) { narrow = .all }
            }
        }
        .padding(.vertical, MPSpacing.xl)
    }
}
