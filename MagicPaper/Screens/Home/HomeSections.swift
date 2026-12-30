import SwiftUI

// Çayırın altı (karar: 26 Aralık 2026, Batuhan: "ebeveynlerin ve çocukların kolayca
// anlayacağı şekilde sade net"). Tek düz zemin, üç bölüm, hepsi aynı soldan hizalı.
// Gece zemin koyu: renkler `HomeInk`'ten.

/// Düz zeminin yazı ve kart renkleri; gece açık yazı, koyu kart.
struct HomeInk: Equatable {
    let isNight: Bool

    /// Ana sayfa dışındaki bütün çocuk sayfaları.
    static let day = HomeInk(isNight: false)

    var title: Color { isNight ? MP.C.Meadow.inkNight : MP.C.Meadow.ink }
    var muted: Color { isNight ? MP.C.Meadow.mutedNight : MP.C.Meadow.muted }
    var action: Color { isNight ? MP.C.Meadow.accentNight : MPColor.actionPrimary }
    var card: Color { isNight ? MP.C.Meadow.cardNight : MP.C.Meadow.card }
    var cardEdge: Color { isNight ? MP.C.Meadow.cardEdgeNight : MP.C.Meadow.cardEdge }
    var track: Color { isNight ? MP.C.Meadow.trackNight : MP.C.Meadow.track }
}

/// Bölüm: başlık, isteğe bağlı "Hepsi", içerik.
struct HomeBlock<Content: View>: View {
    let title: String
    let ink: HomeInk
    var onAll: (() -> Void)? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            HStack(alignment: .firstTextBaseline, spacing: MPSpacing.sm) {
                Text(LocalizedStringKey(title)).mpText(.section).fontWeight(.bold).foregroundStyle(ink.title)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: MPSpacing.sm)
                if let onAll {
                    Button {
                        MPHaptics.tap()
                        onAll()
                    } label: {
                        HStack(spacing: MPSpacing.xxs) {
                            Text("Hepsi").mpText(.supporting).fontWeight(.bold)
                            MPIcon("chevron.right", size: MP.G.xs, weight: .bold)
                        }
                        .foregroundStyle(ink.action)
                        // Dokunma alanı büyük, başlık satırını uzatmaz.
                        .contentShape(Rectangle().inset(by: -MPSpacing.md))
                    }
                    .buttonStyle(MPPressStyle())
                    .accessibilityHint(LocalizedStringKey(title))
                }
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// "Devam et"in satırı: kapak, ad, nerede kaldığı ve oynat dairesi.
struct HomeContinueRow: View {
    let art: MPBookCover.Art
    let title: String
    /// "Sayfa 3 / 8" ya da "3. bölüm hazır".
    let note: String
    /// 0...1; `nil` çubuk yok (seri bölümü).
    var progress: Double? = nil
    /// Okul öncesi: sayfa sayısı yazılmaz, çubuk söyler.
    var hidesNote = false
    let ink: HomeInk
    /// Okuyucu bu kapaktan büyür.
    var zoomID: String? = nil
    let label: String
    let hint: String
    let action: () -> Void

    @Environment(\.mpReaderZoom) private var zoom
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button {
            MPHaptics.tap()
            action()
        } label: {
            HStack(spacing: MPSpacing.lg) {
                if !typeSize.isAccessibilitySize {
                    HomeBook(art: art, width: 46)
                        .mpZoomSource(zoomID ?? "home-continue", in: zoomID == nil ? nil : zoom)
                }
                VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                    Text(title).mpText(.cardTitle).foregroundStyle(ink.title)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                        .fixedSize(horizontal: false, vertical: true)
                    if !hidesNote {
                        Text(note).mpText(.footnote).foregroundStyle(ink.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let progress {
                        bar(progress).padding(.top, MPSpacing.xxs)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                MPIcon("play.fill", size: MP.G.sm, weight: .bold)
                    .foregroundStyle(ink.isNight ? MPColor.actionPrimary : MPColor.textOnAction)
                    .frame(width: MPSize.circleButton, height: MPSize.circleButton)
                    .background(ink.isNight ? MP.C.Meadow.card : MPColor.actionPrimary, in: Circle())
            }
            .padding(.vertical, MPSpacing.md)
            .padding(.leading, MPSpacing.lg)
            .padding(.trailing, MPSpacing.md)
            .mpEdge(fill: ink.card, edge: ink.cardEdge, radius: MPRadius.card, width: MP.E.widthLG)
        }
        .buttonStyle(MPPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityHint(LocalizedStringKey(hint))
        .accessibilityAddTraits(.isButton)
    }

    private func bar(_ progress: Double) -> some View {
        GeometryReader { geo in
            Capsule().fill(ink.track)
                .overlay(alignment: .leading) {
                    Capsule().fill(ink.isNight ? MP.C.Meadow.accentNight : MPColor.actionPrimary)
                        .frame(width: geo.size.width * min(max(progress, 0.06), 1))
                }
        }
        .frame(height: MPSpacing.sm)
        .frame(maxWidth: 180)
    }
}

/// "Bir masal seç" rafı: büyük, dik duran kapaklar; parmak bırakınca kapağa oturur.
struct HomeShelfRow: View {
    let items: [ClassicItem]
    let ink: HomeInk
    let onOpen: (ClassicItem) -> Void

    static let coverWidth: CGFloat = 140
    @Environment(\.pageGutter) private var gutter

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: MPSpacing.xl) {
                ForEach(items) { item in
                    Button {
                        MPHaptics.tap()
                        onOpen(item)
                    } label: {
                        VStack(alignment: .leading, spacing: MPSpacing.md) {
                            HomeBook(art: .image(item.cover, focus: item.coverFocus), width: Self.coverWidth)
                            Text(item.title).mpText(.supporting).fontWeight(.bold).foregroundStyle(ink.title)
                                .lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(width: Self.coverWidth, alignment: .leading)
                    }
                    .buttonStyle(MPPressStyle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(item.title), \(item.meta)")
                    .accessibilityAddTraits(.isButton)
                }
            }
            .scrollTargetLayout()
            .padding(.vertical, MPSpacing.xxs)
        }
        .contentMargins(.horizontal, gutter, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollClipDisabled()
        .padding(.horizontal, -gutter)
    }
}
