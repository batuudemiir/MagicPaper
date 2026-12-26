import SwiftUI

#if DEBUG
/// Okuyucu hazır bir masalla (yalnızca DEBUG): `-mpDemo YES -mpReaderPreview day`.
/// `night` uyku masalı, `older` 7-10 yaşın paragraf düzeni, `lantern` beş arkadaştan
/// biri olmayan masal; `picture` katalogdaki resimli kitap (`-mpReaderTale <slug>`); `-mpReaderPage 3` sayfayı seçer (0'dan). UI testleri de bunu açar.
struct ReaderPreviewView: View {
    enum Kind: String { case day, night, older, lantern, picture }

    @StateObject private var app = MPAppState()
    @ObservedObject private var settings = MPSettingsStore.shared
    private let story: Story

    init(kind: Kind) { story = kind == .picture ? Self.pictureBook() ?? Self.sample(.day) : Self.sample(kind) }

    var body: some View {
        StoryReaderView(story: story, startingPage: UserDefaults.standard.integer(forKey: "mpReaderPage"))
            .environmentObject(app)
            .environmentObject(settings)
            .mpAllowsLandscape()
    }

    private static func pictureBook() -> Story? {
        let slug = UserDefaults.standard.string(forKey: "mpReaderTale") ?? "dudugunu-unutan-tren"
        return ClassicsCatalog.bundled.file.tales.first { $0.slug == slug }.map {
            ClassicReading.story(for: $0, narration: .soft, childID: nil, childName: "Deniz", savedPage: nil)
        }
    }

    private static let texts = [
        "Fısıldayan Orman’da sabah oldu. Deniz patikaya çıktı. Tarçın da onunla yürüdü.",
        "Tarçın durdu. Tahtaya burnunu uzattı. Tahta yağmur kokuyordu.",
        "Tahtanın üstünde bir ok vardı. Ok iki parçaydı. Parçalar birbirine bakmıyordu.",
        "Deniz bir parçayı eline aldı. Çevirdi. “Böyle olabilir mi?” dedi.",
        "Tarçın geri çekildi. İkisi de tahtaya baktı. Rüzgâr bir yaprak getirdi.",
        "Yaprak tahtanın yanına düştü. Ucu patikayı gösteriyordu.",
        "Deniz son parçayı yerine koydu. Ok tamamlandı. Şimdi yol belliydi.",
        "İkisi patikadan eve döndü. Kapının önünde durdular. Orman arkalarında sessizdi."
    ]

    /// Gerçek havuz resimleri: ikisinde masalın arkadaşı var, birinde yok.
    private static func sample(_ kind: Kind) -> Story {
        let friend = WorldFriend.tarcin.companionID
        var story = Story(title: "Patikadaki Ok", childName: "Deniz", theme: .fantasy, language: .turkish, status: .completed,
                          pages: texts.map { text in
                              // Paragraf düzeni daha uzun sayfayla gelir.
                              StoryPage(title: "", text: kind == .older ? text + "\n\n" + texts[3] + " " + texts[4] : text, imagePrompt: "")
                          })
        story.origin = StoryOrigin(seed: "reader-preview", storyIdeaID: nil, blueprintID: "preview", settingID: "preview",
                                   companionID: kind == .lantern ? "preview" : friend, discoveryID: "preview",
                                   fingerprint: "preview", catalogVersion: "preview", worldID: "orman",
                                   modeID: kind == .night ? "bedtime" : "adventure", selectionStrategy: "direct",
                                   ageBand: kind == .older ? "7-8" : "5-6")
        guard let policy = P56StoryArtPolicy.bundledRelease else { return story }
        let friends = policy.assets.filter { $0.subjectID == friend }
        let things = policy.assets.filter { $0.subjectID.hasPrefix("v4_object") }
        for (page, asset) in [(1, friends.first), (3, things.first), (6, friends.last)] {
            guard let asset, page < story.pages.count else { continue }
            story.pages[page].art = StoryPageArt(
                role: "spot", altText: asset.altText, sourceID: asset.assetID, schemaVersion: 1,
                assetRevision: asset.revision, assetDigest: asset.digest, styleRevision: asset.styleRevision,
                bundledFileName: asset.fileName, subjectID: asset.subjectID, subjectState: asset.subjectState,
                variantIDs: ["p56_runtime_p56_v4_preview"], authoredSourceFingerprint: asset.digest,
                bindingPolicyVersion: policy.bindingPolicyVersion, catalogVersion: policy.packageVersion)
        }
        return story
    }
}
#endif
