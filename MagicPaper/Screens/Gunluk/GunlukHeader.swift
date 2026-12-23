// GunlukHeader.swift
// Masallar'ın öne çıkan kitabı: sayfa başlığının altında, kapağı bütün
// görünen bir kitap kartı. Sıra `ClassicsCatalog.headerSlides`'ta.

import SwiftUI

/// Kaydırılan "öne çıkan kitap" kartı (13 Kasım 2026: tam ekran vitrinin yerine).
///
/// - Kapak kırpılmış bir sahne değil, raflardaki gibi dik bir kitap: çocuk
///   aynı kapağı rafta da tanır (Batuhan, 13 Kasım: slaytta kapak belirsizdi).
/// - Yanında etiket, ad, meta ve küçük "Oku"; kart beyaz, sert alt kenarlı.
/// - Sayfa noktaları kartın altında.
/// - Kendiliğinden geçiş yavaş (7 sn) ve tek yönlü; kullanıcı kaydırınca durur,
///   Hareketi Azalt açıkken hiç başlamaz (sakin UX, tasarım yasası: hareket).
struct GunlukHeaderCarousel: View {
    let slides: [ClassicHeaderSlide]
    let onOpen: (ClassicTale) -> Void
    let onRead: (ClassicTale) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var accessibleLayout: Bool { dynamicTypeSize.isAccessibilitySize || voiceOver }
    /// Döngüdeki konum (`GunlukLoop`): slayt `position % slides.count`.
    @State private var selection: Int?
    @State private var userTookOver = false
    /// Konum başına oturma: parmak bırakılıp kart durunca bir kez.
    @State private var settles: [Int: Int] = [:]


    private static let coverWidth: CGFloat = 120
    private static let coverHeight: CGFloat = 168

    private static let autoAdvance: UInt64 = 7_000_000_000

    private var current: Int {
        guard !slides.isEmpty else { return 0 }
        return (selection ?? 0) % slides.count
    }

    var body: some View {
        VStack(spacing: MPSpacing.md) {
            if accessibleLayout {
                ForEach(Array(slides.enumerated()), id: \.offset) { _, slide in
                    slideView(slide)
                }
            } else {
                pager
            }
            if slides.count > 1 && !accessibleLayout {
                MPPageDots(count: slides.count, current: current)
                    .accessibilityHidden(true)
            }
        }
        .task(id: selection) { await advanceLater() }
        .onChange(of: accessibleLayout) { _, enabled in if enabled { userTookOver = true } }
        .onChange(of: reduceMotion) { _, enabled in if enabled { userTookOver = true } }
        .onAppear { if selection == nil { selection = GunlukLoop.start(count: slides.count) } }
        // Kenara yaklaşınca ortadaki aynı slayta görünmeden atlar: sondan sonra
        // baş gelir, kaydırma iki yönde de bitmez.
        .onChange(of: selection) { _, position in
            guard let position, let centered = GunlukLoop.recentered(position, count: slides.count) else { return }
            var jump = Transaction()
            jump.disablesAnimations = true
            withTransaction(jump) { selection = centered }
        }
    }

    // MARK: - Sayfalar

    private var pager: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: MPSpacing.md) {
                ForEach(0..<GunlukLoop.length(count: slides.count), id: \.self) { position in
                    slideView(slides[position % slides.count])
                        .mpPose(on: settles[position, default: 0], seconds: MP.M.cardSettle,
                                pose: MPMoment.settle(at:))
                        .containerRelativeFrame(.horizontal)
                        .id(position)
                }
            }
            .scrollTargetLayout()
            // Kartın sert alt kenarı kesilmesin.
            .padding(.bottom, MP.E.widthLG + MPSpacing.xxs)
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $selection)
        .modifier(AfterRelease { if let selection { settles[selection, default: 0] += 1 } })
        .simultaneousGesture(DragGesture(minimumDistance: 8).onChanged { _ in userTookOver = true })
    }

    private func slideView(_ slide: ClassicHeaderSlide) -> some View {
        let layout = accessibleLayout
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: MPSpacing.lg))
            : AnyLayout(HStackLayout(alignment: .center, spacing: MPSpacing.lg))
        return layout {
            Button { onOpen(slide.tale) } label: {
                ClassicCoverTile(asset: slide.tale.cover, focus: slide.tale.coverFocus, seed: slide.tale.title,
                                 width: Self.coverWidth, height: Self.coverHeight)
            }
            .buttonStyle(MPPressStyle())
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: MPSpacing.sm) {
                Button { onOpen(slide.tale) } label: {
                    VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                        Text(slide.eyebrow).mpText(.eyebrow).foregroundStyle(MPColor.actionPrimary)
                            .lineLimit(accessibleLayout ? nil : 1).minimumScaleFactor(accessibleLayout ? 1 : 0.7)
                        Text(slide.tale.title).mpText(.section).foregroundStyle(MPColor.textPrimary)
                            .lineLimit(accessibleLayout ? nil : 3).minimumScaleFactor(accessibleLayout ? 1 : 0.7)
                            .multilineTextAlignment(.leading)
                        Text(slide.tale.fullMeta).mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                            .lineLimit(accessibleLayout ? nil : 2).minimumScaleFactor(accessibleLayout ? 1 : 0.7)
                            .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(slide.eyebrow): \(slide.tale.title). \(slide.tale.fullMeta)")
                .accessibilityHint("Masalın sayfasını açar")

                MPButton(title: slide.actionTitle,
                         systemImage: slide.kind == .resume ? "play.fill" : "book",
                         kind: .secondary, size: .small) { onRead(slide.tale) }
                    .accessibilityHint("\(slide.tale.title) masalını okuyucuda açar")
            }
        }
        .padding(MPSpacing.lg)
        .frame(height: accessibleLayout ? nil : Self.coverHeight + MP.E.widthLG + MPSpacing.lg * 2)
        .mpKidSurface(MPColor.backgroundSurface, edge: MPWorldTone.lav.edge)
    }

    // MARK: - Kendiliğinden geçiş

    private func advanceLater() async {
        guard !reduceMotion, !voiceOver, !accessibleLayout, !userTookOver, slides.count > 1 else { return }
        try? await Task.sleep(nanoseconds: Self.autoAdvance)
        guard !Task.isCancelled, !reduceMotion, !voiceOver, !accessibleLayout, !userTookOver else { return }
        let next = (selection ?? GunlukLoop.start(count: slides.count)) + 1
        withAnimation(MP.M.gated(MP.M.page)) { selection = next }
    }
}

/// Parmakla kaydırılan sıranın durduğu an. Sürüklerken ve kendiliğinden
/// geçişte çalışmaz; iOS 17'de kaydırma evresi okunamadığı için oturma yok.
private struct AfterRelease: ViewModifier {
    let action: () -> Void
    @State private var touched = false

    init(_ action: @escaping () -> Void) { self.action = action }

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollPhaseChange { _, phase in
                if phase == .interacting { touched = true }
                if phase == .idle, touched {
                    touched = false
                    action()
                }
            }
        } else {
            content
        }
    }
}
