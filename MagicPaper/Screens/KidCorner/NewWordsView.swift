import SwiftUI

/// Kelimeler (karar: 30 Aralık 2026, Batuhan: "make simple"; eski adı Yeni kelimelerim).
/// Okunmuş sayfalardaki sözlük kelimeleri (`MPVocabulary.collectedWords`), yeniden eskiye,
/// birer birer. Sayaç, hedef ve kıyas yok (CLAUDE.md ilke 7).
struct NewWordsView: View {
    let profile: UserProfile
    let onClose: () -> Void

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @ObservedObject private var speech = MPSpeech.shared
    @State private var words: [MPVocabulary.CollectedWord] = []
    @State private var index = 0
    @State private var speakingID: String?
    @State private var isReady = false

    var body: some View {
        KidPlainPage(title: "Kelimeler", onBack: close) {
            if words.indices.contains(index) {
                WordDeck(words: words, index: $index, speakingID: speech.isSpeaking ? speakingID : nil, onListen: listen)
                    .padding(.top, MPSpacing.sm)
            } else if isReady {
                VStack(spacing: MPSpacing.md) {
                    MascotTouch(mascot: .reading, width: 150)
                    HillWords(title: "Henüz kelime yok", note: "Masalda altı noktalı bir kelimeye dokun, buraya gelsin.") {
                        HillMainButton(title: "Masal yaz") { app.startStoryCreation() }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, MPSpacing.xxl)
            }
        }
        .task(id: profile.id) { refresh() }
        .onChange(of: storyManager.stories) { _, _ in refresh() }
        .onChange(of: index) { _, _ in stop() }
        .onDisappear(perform: stop)
    }

    private func refresh() {
        words = MPVocabulary.collectedWords(in: storyManager.stories.filter { $0.belongs(to: profile) })
            .sorted { $0.date > $1.date }
        if !words.indices.contains(index) { index = 0 }
        isReady = true
    }

    /// Kelimeyi ve anlamını okur ya da susturur. Okunurken altı çizilir.
    private func listen(_ item: MPVocabulary.CollectedWord) {
        MPHaptics.tap()
        if speakingID == item.id, speech.isSpeaking {
            stop()
        } else {
            speakingID = item.id
            speech.speak("\(item.word.term). \(item.word.meaning)")
        }
    }

    private func stop() {
        guard speakingID != nil else { return }
        speech.stop()
        speakingID = nil
    }

    private func close() {
        stop()
        onClose()
    }
}
