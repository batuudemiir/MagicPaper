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

/// Biten her masal buraya bir çıkartma bırakır (Faz 9). Eksik sayısı, "hepsini
/// topla" yok; son hücre kesikli: sıradaki masal.
struct StickerAlbumView: View {
    let profile: UserProfile

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @ObservedObject private var classics = ClassicProgressStore.shared
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var opened: MPSticker?
    /// Pencerede "Masalı aç" seçildi: pencere kapanınca okunur (iki modal üst üste açılmaz).
    @State private var pendingRead: Story?
    /// Albüm açılınca bir kez yapışan yeni çıkartma.
    @State private var freshID: String?
    @State private var sticks = 0
    @State private var nudges = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// En yeni çıkartma sayfaya konar, komşuları kıpırdar. Hareketi Azalt'ta yerindedir.
    private func stickFresh() {
        guard MPStickerNews.shared.isFresh(profile.id), !reduceMotion,
              let newest = MPStickerAlbum.byMonth(stickers).first?.stickers.first else { return }
        freshID = newest.id
        Task { @MainActor in
            sticks += 1
            try? await Task.sleep(for: .seconds(MP.M.StickBeat.hit))
            nudges += 1
            MPHaptics.tap()
        }
    }

    private var stickers: [MPSticker] {
        MPStickerAlbum.stickers(for: profile, stories: storyManager.stories, classics: classics.entries)
    }

    var body: some View {
        let all = stickers
        // Menü sayfalarının ortak çatısı (23 Kasım 2026): mor gök, beyaz tanıtım kartı.
        MPSkyPage(title: "Çıkartma albümüm", onBack: { app.router.closeKidPage() }) {
            if !all.isEmpty {
                MPSkyIntro(mascot: .happy, headline: "\(all.count) çıkartma",
                           message: "Her bitirdiğin masal buraya bir çıkartma bırakır.", tone: .pink)
            }
        } content: {
            if all.isEmpty {
                MPStateView(mascot: .reading, title: "Albümün henüz boş",
                            message: "İlk masalı bitirince ilk çıkartman gelir.") {
                    MPButton(title: "Masal yaz", systemImage: "wand.and.sparkles") { app.startStoryCreation() }
                }
            } else {
                ForEach(Array(MPStickerAlbum.byMonth(all).enumerated()), id: \.offset) { index, group in
                    VStack(alignment: .leading, spacing: MPSpacing.lg) {
                        MPSectionHeader(title: group.title)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: MPSpacing.md),
                                                 count: typeSize.isAccessibilitySize ? 2 : 3),
                                  spacing: MPSpacing.xl) {
                            ForEach(group.stickers) { sticker in
                                Button { MPHaptics.tap(); opened = sticker } label: { cell(sticker) }
                                    .buttonStyle(MPPressStyle())
                                    .zIndex(sticker.id == freshID ? 1 : 0)
                                    .accessibilityLabel("\(sticker.title) çıkartması")
                            }
                            if index == 0 { nextSlot }
                        }
                    }
                }
            }
        }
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

    private func cell(_ sticker: MPSticker) -> some View {
        VStack(spacing: MPSpacing.xs) {
            if sticker.id == freshID {
                MPClock(run: sticks, seconds: MP.M.StickBeat.total, waits: true) { t in
                    landing(sticker, StickMotion.frame(at: t))
                }
            } else {
                StickerView(sticker: sticker, size: 96)
                    .mpPose(on: nudges, seconds: MP.M.cardSettle, pose: MPMoment.settle(at:))
            }
            Text(sticker.title).mpText(.footnote).foregroundStyle(MPColor.textPrimary)
                .lineLimit(2).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: MPSize.minTouchHero)
    }

    /// Yukarıdan gelir, yapışır; kenarı geç oturur, üstünden ışık geçer.
    private func landing(_ sticker: MPSticker, _ f: StickFrame) -> some View {
        StickerView(sticker: sticker, size: 96)
            .overlay {
                Capsule()
                    .fill(MP.C.textOnArt.opacity(0.6))
                    .frame(width: MP.S.x5)
                    .blur(radius: MP.S.x2)
                    .rotationEffect(.degrees(20))
                    .offset(x: -96 + 192 * f.shine)
                    .opacity(f.shine > 0 && f.shine < 1 ? 1 : 0)
                    .mask(Circle())
            }
            .rotation3DEffect(.radians(f.peel), axis: (x: 1, y: -0.6, z: 0), anchor: .topLeading, perspective: 0.5)
            .rotationEffect(.radians(f.angle))
            .scaleEffect(f.scale)
            .offset(y: f.lift)
            .opacity(f.opacity)
    }

    /// Sıradaki masalın yeri: sayı söylemez, yalnızca davet eder.
    private var nextSlot: some View {
        VStack(spacing: MPSpacing.xs) {
            Circle()
                .strokeBorder(MPColor.borderDashed, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                .frame(width: 96, height: 96)
            Text("Sıradaki masal").mpText(.footnote).foregroundStyle(MPColor.textSecondary)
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
