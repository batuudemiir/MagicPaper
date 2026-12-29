import SwiftUI

/// Bir masalın çıkartması: yuvarlak kâğıt, kalın beyaz kenar, kapağın sanatı.
/// Hafif eğik durur; eğim masalın kimliğinden gelir, her açılışta aynı.
struct StickerView: View {
    let sticker: MPSticker
    var size: CGFloat = 104

    private var tilt: Double {
        let seed = sticker.id.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF }
        return Double(seed % 13) - 6
    }

    var body: some View {
        face
            .frame(width: size, height: size, alignment: .top)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(MPColor.backgroundSurface, lineWidth: size * 0.07))
            .mpShadow(MP.Sh.card)
            .rotationEffect(.degrees(tilt))
            .accessibilityHidden(true)
    }

    /// Boyalı kapak daireye kırpılır. Başlık kapağı kırpılmaz: içindeki ad
    /// dairenin kenarına düşüp kesiliyordu ve ad zaten çıkartmanın altında
    /// yazıyor; çıkartma mod tonunda ve mod simgesiyle çizilir.
    @ViewBuilder
    private var face: some View {
        switch sticker.art {
        case .title(_, let tone, let modeSymbol, let worldSymbol, _, _):
            ZStack {
                tone.soft
                MPIcon(modeSymbol ?? worldSymbol, size: size * 0.38, weight: .semibold)
                    .foregroundStyle(tone.deep)
            }
        default:
            MPBookCover(art: sticker.art, width: size)
        }
    }
}

// MARK: - Odam → Çıkartma albümüm

/// Biten her masal buraya bir çıkartma bırakır (Faz 9). Tepede açık albüm
/// (`StickerAlbumScene`), altında aylar. Eksik sayısı, "hepsini topla" yok; son hücre
/// kesikli: sıradaki masal.
struct StickerAlbumView: View {
    let profile: UserProfile

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @ObservedObject private var classics = ClassicProgressStore.shared
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @State private var opened: MPSticker?
    /// Pencerede "Masalı aç" seçildi: pencere kapanınca okunur (iki modal üst üste açılmaz).
    @State private var pendingRead: Story?
    /// Albüm açılınca bir kez yapışan yeni çıkartma.
    @State private var freshID: String?
    @State private var sticks = 0
    @State private var landings = 0
    @State private var isNight = KidNight.isNight()

    private static let scene: CGFloat = 136

    private var stickers: [MPSticker] {
        MPStickerAlbum.stickers(for: profile, stories: storyManager.stories, classics: classics.entries)
    }

    /// En yeni çıkartma sayfaya konar. Hareketi Azalt'ta yerindedir.
    private func stickFresh() {
        guard MPStickerNews.shared.isFresh(profile.id), !reduceMotion, !holdsStill,
              let newest = stickers.first else { return }
        freshID = newest.id
        Task { @MainActor in
            sticks += 1
            try? await Task.sleep(for: .seconds(MP.M.StickBeat.hit))
            landings += 1
            MPHaptics.tap()
            if !isNight { MPSound.play(.ready) }
        }
    }

    var body: some View {
        let all = stickers
        HillPaperPage(sky: .kid(MP.C.Pages.stickers, isNight: isNight, scene: Self.scene),
                      sceneHeight: Self.scene, apron: 8, rises: true) {
            HillPageHeader(title: "Çıkartma albümüm", isNight: isNight) { app.router.closeKidPage() }
        } scene: { stage in
            StickerAlbumScene(stickers: all, stage: stage, isNight: isNight, freshID: freshID,
                              sticks: sticks, landings: landings)
        } content: {
            if all.isEmpty {
                HillWords(title: "İlk sayfa seni bekliyor",
                          note: "İlk masalı bitirince çıkartman gelip buraya yapışır.") {
                    HillMainButton(title: "Masal yaz") { app.startStoryCreation() }
                }
            } else {
                HillWords(title: "\(all.count) çıkartman var",
                          note: "Her bitirdiğin masal buraya bir çıkartma bırakır.")
                ForEach(Array(MPStickerAlbum.byMonth(all).enumerated()), id: \.offset) { index, group in
                    month(group.title, group.stickers, isLatest: index == 0)
                }
            }
        }
        .mpKidNight($isNight)
        // Düzen 10: albüm açılınca Odam'daki taze çıkartma noktası kalkar.
        .onAppear {
            stickFresh()
            MPStickerNews.shared.clear(profile.id)
        }
        .sheet(item: $opened, onDismiss: {
            if let story = pendingRead {
                pendingRead = nil
                // Bitmiş masal albümden baştan, kapaktan açılır; yarım kalan kaldığı yerden.
                app.read(story, fromStart: story.isFinished)
            }
        }) { sticker in
            let story = storyManager.stories.first { $0.id.uuidString == sticker.id }
            StickerSheet(sticker: sticker,
                         colophon: story.map {
                             StoryColophon.colophon(childName: $0.childName,
                                                    ordinal: StoryColophon.ordinal(of: $0, among: storyManager.stories),
                                                    language: $0.language)
                         },
                         onOpen: story.map { story in { pendingRead = story; opened = nil } },
                         onClose: { opened = nil })
        }
    }

    private func month(_ title: String, _ stickers: [MPSticker], isLatest: Bool) -> some View {
        VStack(alignment: .leading, spacing: MPSpacing.lg) {
            MPSectionHeader(title: title)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: MPSpacing.md, alignment: .top),
                                     count: typeSize.isAccessibilitySize ? 2 : 3),
                      spacing: MPSpacing.xl) {
                ForEach(stickers) { sticker in
                    Button { MPHaptics.tap(); opened = sticker } label: { cell(sticker) }
                        .buttonStyle(MPPressStyle())
                        .accessibilityLabel("\(sticker.title) çıkartması")
                }
                if isLatest { nextSlot }
            }
        }
    }

    private func cell(_ sticker: MPSticker) -> some View {
        VStack(spacing: MPSpacing.sm) {
            Color.clear.aspectRatio(0.95, contentMode: .fit)
                .overlay {
                    GeometryReader { geo in
                        StickerFace(sticker: sticker, width: geo.size.width, height: geo.size.height)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: MPRadius.md, style: .continuous))
                .padding(MPSpacing.xs)
                .mpEdge(fill: MP.C.Pages.white, edge: HomeInk(isNight: isNight).cardEdge, radius: MPRadius.card,
                        width: MP.E.widthLG)
            Text(sticker.title).mpText(.footnote).fontWeight(.bold).foregroundStyle(HomeInk(isNight: isNight).title)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 2).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    /// Sıradaki masalın yeri: sayı söylemez, yalnızca davet eder.
    private var nextSlot: some View {
        VStack(spacing: MPSpacing.sm) {
            RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous)
                .strokeBorder(MP.C.Pages.slot, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                .aspectRatio(0.95, contentMode: .fit)
            Text("Sıradaki masal").mpText(.footnote).foregroundStyle(HomeInk(isNight: isNight).muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}

/// Çıkartmaya dokununca: büyük çıkartma, ad ve tarih.
private struct StickerSheet: View {
    let sticker: MPSticker
    /// Künye satırı (düzen 6): "İrem'in 9. masalı". Klasikte yok.
    var colophon: String? = nil
    /// "Masalı aç"; klasik çıkartmada yok.
    var onOpen: (() -> Void)? = nil
    let onClose: () -> Void

    var body: some View {
        MPSheet(title: sticker.title, onClose: onClose) {
            VStack(spacing: MPSpacing.lg) {
                StickerView(sticker: sticker, size: 180)
                Text(sticker.date.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "tr_TR"))))
                    .mpText(.supporting).foregroundStyle(MPColor.textSecondary)
                if let colophon {
                    Text(colophon).mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, MPSpacing.lg)
        } footer: {
            if let onOpen {
                MPButton(title: "Masalı aç", systemImage: "book", fullWidth: true, action: onOpen)
            }
        }
    }
}
