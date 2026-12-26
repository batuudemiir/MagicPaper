import SwiftUI

/// UIKit'in taşıdığı yaprağın SwiftUI karşılığı.
///
/// Sayfa içeriğini *değer olarak* almaz, durumu kendisi dinler. Sebebi
/// `UIHostingController.rootView`'ın kurulumda bir kez yazılması: sayfa
/// denetleyicisi yaprakları bir kez üretip elinde tuttuğu için, değer olarak
/// verilen tema, yazı boyutu ve kontrol görünürlüğü o yaprakta donup kalıyordu.
/// Okuma ayarlarından yazı boyutunu değiştirmek açık sayfayı değiştirmiyor,
/// kontroller gizlendiğinde künye ekranda kalıyordu.
///
/// `model` ve `app` birer `ObservableObject` olduğu için, onları buradan
/// gözlemlemek yaprağı canlı tutar.
struct StoryLeafView: View {

    let index: Int
    /// The saved story, for what its last leaf offers (FAZ 13 series).
    let story: Story
    @ObservedObject var model: StoryReaderModel
    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var settings: MPSettingsStore

    private var theme: MP.ReadTheme { settings.readingTheme(chosen: app.readTheme) }

    let onClose: () -> Void
    var onGoodNight: () -> Void = {}
    var onGame: (GameEvent) -> Void = { _ in }

    var body: some View {
        switch leaf {
        case .cover:
            // "Kim okusun?" yalnızca okunacak bir ses varsa: cihaz anlatıcısı
            // kapalıyken (`MPFeatures.deviceNarration`) kayıtlı ses gerekir.
            StoryCover(story: model.story, theme: theme,
                       listens: canListen ? app.readerShouldSpeak(settings: settings) : nil,
                       // Çocuğa okuma süresi gösterilmez (24 Kasım 2026 kararı).
                       readingDuration: nil,
                       readerSafeTop: model.readerSafeTop, readerSides: model.readerSides) { listen in
                MPHaptics.selection()
                app.readerVoiceChoice = listen
                // Ayarın kendisi değişmez: seçim bu okumaya ait.
                if !listen { MPSpeech.shared.stop() }
            }

        case .dedication:
            StoryDedicationLeaf(dedication: model.story.dedication, theme: theme, readSize: app.readSize,
                                readerSides: model.readerSides,
                                isCurrent: model.leafIndex == index,
                                alreadyWritten: model.dedicationWritten,
                                onWritten: { model.dedicationWritten = true })

        case .page(let page):
            pageView(page, rise: model.leafIndex == index ? .ready : .waiting)
        case .ending:
            StoryEndingLeaf(
                story: story,
                theme: theme,
                accent: model.story.accent,
                isCurrent: model.leafIndex == index && !model.dayEnded,
                dayGame: model.dayGame,
                gameClosings: model.gameClosings,
                lastPage: lastPage.map { pageView($0, rise: .still) },
                readerSafeTop: model.readerSafeTop,
                onClose: onClose,
                onGoodNight: onGoodNight,
                onGame: onGame
            )
        }
    }

    private func pageView(_ page: ReaderPage, rise: ReaderArtRise) -> StoryPageView {
        StoryPageView(page: page, model: model, app: app, settings: settings, theme: theme, rise: rise)
    }

    /// Masal sonunun kitaba çektiği sayfa.
    private var lastPage: ReaderPage? {
        for leaf in model.story.leaves.reversed() {
            if case .page(let page) = leaf { return page }
        }
        return nil
    }

    private var canListen: Bool {
        MPFeatures.deviceNarration || MPNarration.audio(model.story.id, page: 0) != nil
    }

    private var leaf: ReaderLeaf {
        guard model.story.leaves.indices.contains(index) else { return .ending }
        return model.story.leaves[index]
    }
}

extension StoryPageView {
    /// Okuyucunun o anki ayarlarıyla bir sayfa. Masal sonu ve okuma vakti sahnesi
    /// aynı sayfayı devraldığı için tek yerde kurulur.
    @MainActor
    init(page: ReaderPage, model: StoryReaderModel, app: MPAppState, settings: MPSettingsStore, theme: MP.ReadTheme,
         rise: ReaderArtRise = .still) {
        self.init(
            page: page,
            theme: theme,
            readSize: app.readSize,
            spacing: settings.readSpacing,
            easyReading: settings.easyReading,
            layout: model.story.textLayout,
            childName: model.story.childName,
            openingPortrait: page.index == 0 ? model.story.openingPortrait : nil,
            folio: "\(page.index + 1) / \(model.story.pageCount)",
            // Küçük okurda tepe hiç çekilmez; büyükte çekilince sessiz künye.
            showsFolio: model.story.textLayout == .paragraphs && !model.controlsVisible,
            accent: model.story.accent,
            symbol: model.story.symbol,
            readerSafeTop: model.readerSafeTop,
            readerSafeHeight: model.readerSafeHeight,
            readerSafeBottom: model.readerSafeBottom,
            readerSides: model.readerSides,
            rise: rise,
            night: model.night,
            // Gece kâğıdı uyku masalında sayfa sayfa koyulaşır.
            nightfall: model.night ? ReaderPath.progress(page: page.index, count: model.story.pageCount) : 1,
            held: model.heldSentence,
            room: rise == .still ? nil : model.room
        )
    }
}
