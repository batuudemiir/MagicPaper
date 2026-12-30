// LibraryComponents.swift
// Kitaplığın yapı taşları (20 Ekim 2026; rafsız düzen 13 Kasım 2026): arama
// alanı, "Kaldığın yerden" kartı, kapak duvarı. Dil Ana sayfa ve Günlük'le aynı: beyaz yüzey,
// sert alt kenar (`mpKidSurface`), kapaklar `MPBookCover`.

import SwiftUI

/// Kitap arama alanı: başlık, mod, dünya ve çocuk adında arar.
struct LibrarySearchField: View {
    @Binding var text: String
    var focused: FocusState<Bool>.Binding

    var body: some View {
        HStack(spacing: MPSpacing.md) {
            MPIcon("magnifyingglass", size: MP.G.md, weight: .semibold)
                .foregroundStyle(MPColor.textSecondary)
                .accessibilityHidden(true)
            TextField("Masal, dünya ya da mod ara", text: $text)
                .font(.mp(.cardTitle))
                .foregroundStyle(MPColor.textPrimary)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .focused(focused)
            if !text.isEmpty {
                Button { text = "" } label: {
                    MPIcon("xmark", size: MP.G.sm, weight: .bold).foregroundStyle(MPColor.textSecondary)
                        .frame(width: MP.S.tapMin, height: MP.S.tapMin)
                }
                .accessibilityLabel("Aramayı temizle")
            }
        }
        .padding(.leading, MPSpacing.lg)
        .padding(.trailing, text.isEmpty ? MPSpacing.lg : 0)
        .frame(minHeight: MPSize.inputHeight)
        .mpKidSurface(MPColor.backgroundSurface, edge: MPWorldTone.lav.edge, radius: MPRadius.input)
    }
}

/// "Kaldığın yerden": küçük kapak, başlık, "Sayfa 2 / 6", "Devam". İlerleme
/// çubuğu yok (vizyon planı düzen 3): sayfa sayısı yeter, çubuk yarışı çağırır.
/// 13 Kasım 2026: alçak tek satır; bölüm başlığı yerine kartın içinde küçük
/// üst yazı (`eyebrow`, yalnızca ilk kartta).
struct LibraryContinueCard: View {
    let item: LibraryItem
    var eyebrow: String? = nil
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // En büyük yazı boyutlarında kapak yazının üstüne çıkar; başlık
        // dar bir sütunda ezilmez.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: MPSpacing.md))
            : AnyLayout(HStackLayout(spacing: MPSpacing.lg))
        Button(action: action) {
            layout {
                MPBookCover(art: item.art, width: typeSize.isAccessibilitySize ? 96 : 52)
                VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                    if let eyebrow {
                        Text(eyebrow).mpText(.footnote).fontWeight(.bold).foregroundStyle(MPColor.actionPrimary)
                    }
                    Text(item.title).mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
                        .lineLimit(2).multilineTextAlignment(.leading)
                    Text(item.pageLabel).mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                MPIcon("play.fill", size: MP.G.sm, weight: .bold)
                    .foregroundStyle(MPColor.textOnAction)
                    .frame(width: MP.S.tapMin, height: MP.S.tapMin)
                    .background(MPColor.actionPrimary, in: Circle())
                    .accessibilityHidden(true)
            }
            .padding(MPSpacing.md)
            .mpKidSurface(MPColor.backgroundSurface, edge: MPWorldTone.lav.edge, radius: MPRadius.card)
        }
        .buttonStyle(MPPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([eyebrow, item.title, item.meta, item.pageLabel].compactMap { $0 }.joined(separator: ", "))
        .accessibilityHint("Kaldığın yerden devam eder")
        .accessibilityAddTraits(.isButton)
    }
}

/// Kitaplığın kapak duvarı (13 Kasım 2026, Batuhan: raf sistemi kalktı).
/// Sütun sayısı genişlikten gelir (`PageWidth`). Raf çizgisi yok;
/// her kapak sert alt kenarıyla kendi başına durur, adı ve "Dün · 4 dk" altında. En büyük yazı boyutlarında yarısı kadar sütun.
/// Çocuğun yıldızla aldığı renk (`MPDecor`) kapakların alt kenarında.
///
/// Kapağa dokununca `open`; basılı tutunca kapak yükselir ve altında
/// `menu` açılır (sistemin `contextMenu`'su).
struct LibraryCoverGrid<QuickActions: View>: View {
    let items: [LibraryItem]
    let pageWidth: CGFloat
    /// Sayfanın sütunu (`HillPaperPage.column`).
    var column: CGFloat = PageWidth.textColumn
    /// İri kapaklar: telefonda iki sütun.
    let wide: Bool
    let open: (LibraryItem) -> Void
    @ViewBuilder let menu: (LibraryItem) -> QuickActions
    /// Çocuğun seçtiği renk; `nil` sistemin lavanta kenarı.
    var tone: MPWorldTone? = nil

    @Environment(\.mpReaderZoom) private var readerZoom
    @Environment(\.dynamicTypeSize) private var gridTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.pageInk) private var ink
    @EnvironmentObject private var app: MPAppState

    private var largeText: Bool { gridTypeSize.isAccessibilitySize }
    private var columns: Int {
        PageWidth.coverColumns(content: pageWidth - 2 * PageWidth.gutter(pageWidth, column: column),
                               largeText: largeText, big: wide)
    }
    private var gap: CGFloat { MPSpacing.md }
    private var coverWidth: CGFloat {
        PageWidth.coverWidth(page: pageWidth, column: column, gap: gap, largeText: largeText, big: wide)
    }

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(coverWidth), spacing: gap, alignment: .top), count: columns),
                  alignment: .leading, spacing: MPSpacing.xl) {
            ForEach(items) { item in
                Button {
                    // Faz 13: okuyucu bu kapaktan büyüyerek açılır.
                    app.readerZoomID = item.id
                    open(item)
                } label: {
                    VStack(alignment: .leading, spacing: MPSpacing.sm) {
                        MPBookCover(art: item.art, badge: item.badge, width: coverWidth, edge: tone?.coverEdge)
                            .mpZoomSource(item.id.uuidString, in: readerZoom)
                        label(item)
                    }
                }
                .buttonStyle(MPPressStyle())
                .contextMenu { menu(item) }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel([item.title, item.meta, item.accessibilityStatus]
                    .compactMap { $0 }.joined(separator: ", "))
                .accessibilityAddTraits(.isButton)
                // Süzgeç değişince uymayan kitap çekilir, kalanlar yerine kayar.
                .transition(reduceMotion ? .opacity : .scale(scale: 0.8).combined(with: .opacity))
            }
        }
    }

    /// Kapağın altındaki etiket: başlık kapağında ad zaten kapakta, yalnızca
    /// bilgi; boyalı kapakta ad ve bilgi.
    private func label(_ item: LibraryItem) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            // Kapaktaki ad sabit ölçüde süs; en büyük yazıda ad kapağın altında da yazar.
            if !item.art.showsTitle || gridTypeSize.isAccessibilitySize {
                Text(item.title).mpText(.footnote).fontWeight(.bold).foregroundStyle(ink.title)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(item.meta).mpText(.footnote).foregroundStyle(ink.muted)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: coverWidth, alignment: .leading)
    }
}

/// "Yarım kalanlar" rafının kapağı (26 Kasım 2026): kapak, altında adı ve
/// ince ilerleme çizgisi. Rozet yok: rafın kendisi "yarım" diyor. Dokununca
/// kaldığı yerden okuyucu açılır.
struct LibraryHalfReadCover: View {
    let item: LibraryItem
    let width: CGFloat
    let action: () -> Void

    @Environment(\.mpReaderZoom) private var readerZoom
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.pageInk) private var ink
    @EnvironmentObject private var app: MPAppState
    /// Bu kitabın okuyucusu kapandıkça ayraç yeniden iner.
    @State private var bookmarks = 0

    var body: some View {
        Button {
            app.readerZoomID = item.id
            MPHaptics.tap()
            action()
        } label: {
            VStack(alignment: .leading, spacing: MPSpacing.sm) {
                MPBookCover(art: item.art, width: width, ribbonRoom: MP.S.x3 * 2 + MP.S.x1)
                    .mpZoomSource(item.id.uuidString, in: readerZoom)
                    .overlay(alignment: .topTrailing) {
                        MPClock(run: bookmarks, seconds: MP.M.RibbonBeat.total) { t in
                            ribbon(RibbonMotion.frame(at: t))
                        }
                    }
                MPClock(run: bookmarks, seconds: MP.M.RibbonBeat.total) { t in
                    ProgressLine(fraction: item.progress * RibbonMotion.frame(at: t).line)
                }
                .frame(height: MPSpacing.xs)
                // Başlık kapağında ad zaten kapakta: altında ikinci kez yazılmaz
                // (9 Aralık incelemesi, "tekrar eden" başlıklar).
                if !item.art.showsTitle || typeSize.isAccessibilitySize {
                    Text(item.title).mpText(.footnote).fontWeight(.bold).foregroundStyle(ink.title)
                        .lineLimit(2).multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(item.pageLabel).mpText(.footnote).foregroundStyle(ink.muted)
                    .lineLimit(2).multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: width, alignment: .leading)
        }
        .buttonStyle(MPPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.title), \(item.pageLabel)")
        .accessibilityHint("Kaldığın yerden devam eder")
        .accessibilityAddTraits(.isButton)
        .onChange(of: app.bookmark) { _, mark in
            if mark?.storyID == item.id { bookmarks += 1 }
        }
    }

    /// Kaldığın yerin ayracı: okuyucudan dönünce iner ve sallanır.
    private func ribbon(_ f: RibbonFrame) -> some View {
        MPRibbonShape()
            .fill(MPColor.actionPrimary)
            .frame(width: MP.S.x3, height: MP.S.x8)
            .scaleEffect(y: max(0.001, f.length), anchor: .top)
            .rotationEffect(.radians(f.swing), anchor: .top)
            .padding(.trailing, MP.S.x3)
            .offset(y: -MP.S.x1)
            .accessibilityHidden(true)
    }

    private struct ProgressLine: View {
        let fraction: Double
        var body: some View {
            GeometryReader { geo in
                Capsule().fill(MPColor.ringTrack)
                    .overlay(alignment: .leading) {
                        Capsule().fill(MPColor.actionPrimary)
                            .frame(width: geo.size.width * min(max(fraction, 0.05), 1))
                    }
            }
            .accessibilityHidden(true)
        }
    }
}
