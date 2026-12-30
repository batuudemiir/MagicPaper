import SwiftUI

/// Çıkartma albümüm (karar: 30 Aralık 2026, Batuhan): sayfanın kendisi bir kitap. Kapağı açılır,
/// her ay iki sayfa tutar, parmakla ya da oklarla çevrilir. Yeni çıkartma yerine yapışır.
/// Dokunulan çıkartma yerinden kalkar, büyür ve masalını yeniden okutur; yeniden dokununca
/// yerine döner. Eksik sayısı, "hepsini topla" yok.
struct StickerAlbumView: View {
    let profile: UserProfile

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @ObservedObject private var classics = ClassicProgressStore.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Namespace private var table
    /// Açık olan sayfa; `nil` en yeni ay.
    @State private var chosen: Int?
    /// Yerinden kalkan çıkartma.
    @State private var lifted: MPSticker?
    /// Albüm açılınca bir kez yapışan yeni çıkartma.
    @State private var freshID: String?
    @State private var sticks = 0
    @State private var landings = 0
    @State private var width: CGFloat = 390

    /// Tepenin doruğu albümün alt kenarına yakın.
    private static let scene: CGFloat = 226

    private var stickers: [MPSticker] {
        MPStickerAlbum.stickers(for: profile, stories: storyManager.stories, classics: classics.entries)
    }

    var body: some View {
        let spreads = MPStickerAlbum.spreads(stickers)
        let page = min(chosen ?? .max, max(0, spreads.count - 1))
        let stage = RoomStage(width: width, scene: Self.scene, apron: 0)
        HillPaperPage(sky: RoomSky(color: MP.C.Pages.stickers), sceneHeight: Self.scene, spacing: MPSpacing.xxl,
                      rises: true) {
            HillPageHeader(title: "Çıkartma albümüm") { app.router.closeKidPage() }
        } scene: { _ in
            Color.clear
        } content: {
            AlbumBook(spreads: spreads.isEmpty ? [AlbumSpread(title: "", stickers: [])] : spreads, page: page,
                      width: min(width - 2 * MPSpacing.md, 264 * stage.unit), lifted: lifted, freshID: freshID, sticks: sticks,
                      landings: landings, table: table, onOpened: stickFresh, onPick: lift) { turn($0, spreads.count) }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, -(MPSpacing.screenH - MPSpacing.md))
                .padding(.top, -(stage.height + MPSpacing.lg))
            // Kalkan çıkartma kitabın önünden geçer.
            Group {
                if let lifted {
                    card(lifted)
                } else if spreads.isEmpty {
                    HillWords(title: "İlk çıkartman yolda", note: "Bir masal bitir, buraya yapışsın.")
                } else {
                    month(spreads[page].title, page, spreads.count)
                }
            }
            .frame(maxWidth: .infinity)
            .zIndex(1)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        // Düzen 10: albüm açılınca Odam'daki taze çıkartma noktası kalkar.
        .onAppear {
            if MPStickerNews.shared.isFresh(profile.id), !reduceMotion, !holdsStill { freshID = stickers.first?.id }
            MPStickerNews.shared.clear(profile.id)
        }
    }

    /// Kapak açılınca en yeni çıkartma sayfaya konar. Hareketi Azalt'ta baştan yerindedir.
    private func stickFresh() {
        guard freshID != nil, sticks == 0 else { return }
        sticks += 1
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(MP.M.StickBeat.hit))
            landings += 1
            MPHaptics.tap()
            MPSound.play(.sticker)
            // Yapıştıktan sonra öbürleri gibi bir çıkartmadır.
            try? await Task.sleep(for: .seconds(MP.M.StickBeat.total - MP.M.StickBeat.hit))
            freshID = nil
        }
    }

    // MARK: - Sayfa

    private func turn(_ page: Int, _ count: Int) {
        guard (0..<count).contains(page) else { return }
        lifted = nil
        chosen = page
        MPHaptics.selection()
        MPSound.play(.page)
    }

    /// Ayın adı iki okun arasında; oklar VoiceOver'da da sayfayı çevirir.
    private func month(_ title: String, _ page: Int, _ count: Int) -> some View {
        HStack(spacing: MPSpacing.md) {
            arrow("chevron.left", "Önceki sayfa", to: page - 1, count)
            Text(title).mpText(.section).fontWeight(.bold).foregroundStyle(HomeInk.day.title)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            arrow("chevron.right", "Sonraki sayfa", to: page + 1, count)
        }
        .frame(maxWidth: 420)
    }

    private func arrow(_ symbol: String, _ label: String, to page: Int, _ count: Int) -> some View {
        let works = (0..<count).contains(page)
        return MPCircleButton(systemImage: symbol, accessibilityLabel: label, size: MPSize.minTouchKid) { turn(page, count) }
            .opacity(works ? 1 : 0.3)
            .disabled(!works)
    }

    // MARK: - Kalkan çıkartma

    private func lift(_ sticker: MPSticker) {
        MPHaptics.tap()
        MPSound.play(.twinkle)
        withAnimation(MP.M.gated(MP.M.Hill.settle)) { lifted = sticker }
    }

    private func putBack() {
        MPHaptics.tap()
        withAnimation(MP.M.gated(MP.M.Hill.settle)) { lifted = nil }
    }

    private func card(_ sticker: MPSticker) -> some View {
        VStack(spacing: MPSpacing.lg) {
            HStack(spacing: MPSpacing.lg) {
                Button(action: putBack) {
                    AlbumSticker(sticker: sticker)
                        .matchedGeometryEffect(id: sticker.id, in: table)
                        .frame(width: 104, height: 128)
                }
                .buttonStyle(MPPressStyle())
                .accessibilityLabel("\(sticker.title) çıkartmasını yerine koy")
                Text(sticker.title).mpText(.section).fontWeight(.bold).foregroundStyle(HomeInk.day.title)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
            }
            if let read = reading(sticker) {
                HillMainButton(title: "Masalı yeniden oku", action: read)
            }
        }
        .frame(maxWidth: 420)
    }

    /// Çocuğun masalı ya da klasik; ikisi de baştan açılır, yarım kalan kaldığı yerden.
    private func reading(_ sticker: MPSticker) -> (() -> Void)? {
        guard let id = UUID(uuidString: sticker.id) else { return nil }
        if let story = storyManager.stories.first(where: { $0.id == id }) {
            return { app.read(story, fromStart: story.isFinished) }
        }
        return ClassicsLibrary.shared.tale(id).map { tale in { app.readClassic(tale) } }
    }
}
