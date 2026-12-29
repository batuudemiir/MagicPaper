import SwiftUI

/// 15 · Yeni kelimelerim (`YeniKelimeler`).
///
/// Okunmuş sayfalarda geçen sözlük kelimeleri (`MPVocabulary.collectedWords`). Tepede son
/// altı kelimenin ağacı (`WordTreeScene`), altında seçili kelimenin kartı ve liste. Kart
/// kelimeyi, anlamını ve masaldaki cümlesini okur. Sayaç yalnızca toplananı söyler;
/// hedef, kıyas ya da "az kaldı" yok (CLAUDE.md ilke 7).
struct NewWordsView: View {
    let profile: UserProfile
    let onClose: () -> Void

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @ObservedObject private var speech = MPSpeech.shared
    /// `nil`: bu hafta kelime varsa bu hafta, yoksa hepsi.
    @State private var weekChoice: Bool?
    @State private var selectedID: String?
    @State private var speakingID: String?
    @State private var shakes = 0
    @State private var isNight = KidNight.isNight()
    @State private var scroll = HillScroll()

    private static let scene: CGFloat = 168
    private var ink: HomeInk { HomeInk(isNight: isNight) }

    private var all: [MPVocabulary.CollectedWord] {
        MPVocabulary.collectedWords(in: storyManager.stories.filter { $0.belongs(to: profile) })
    }

    var body: some View {
        let words = all
        let week = MPVocabulary.collectedThisWeek(words)
        let thisWeekOnly = weekChoice ?? !week.isEmpty
        let selected = words.first { $0.id == selectedID } ?? words.max { $0.date < $1.date }
        HillPaperPage(sky: .kid(MP.C.Pages.words, isNight: isNight, scene: Self.scene),
                      sceneHeight: Self.scene, apron: 4, rises: true, scroll: scroll) {
            HillPageHeader(title: "Yeni kelimelerim", isNight: isNight, onBack: close)
        } scene: { stage in
            WordTreeScene(words: words, selectedID: selected?.id, stage: stage, isNight: isNight, shakes: shakes) {
                select($0)
            }
        } content: {
            if let selected {
                card(selected)
                VStack(alignment: .leading, spacing: MPSpacing.md) {
                    MPSectionHeader(title: "\(words.count) kelime topladın")
                    MPFlowLayout(spacing: MPSpacing.sm) {
                        MPChip(title: "Bu hafta", isSelected: thisWeekOnly, height: MPSize.chipHeightKid) { weekChoice = true }
                        MPChip(title: "Tümü", isSelected: !thisWeekOnly, height: MPSize.chipHeightKid) { weekChoice = false }
                    }
                    if thisWeekOnly, week.isEmpty {
                        Text("Bu hafta yeni kelime yok. Masal okurken altı noktalı kelimelere dokun.")
                            .mpText(.body).foregroundStyle(ink.muted).fixedSize(horizontal: false, vertical: true)
                    }
                    LazyVStack(spacing: MPSpacing.sm) {
                        ForEach(thisWeekOnly ? week : words) { item in row(item, isSelected: item.id == selected.id) }
                    }
                }
            } else {
                HillWords(title: "Ağaç tomurcuklandı",
                          note: "Masal okurken altı noktalı kelimelere dokun. Her biri burada yaprak olur.") {
                    HillMainButton(title: "Masal yaz") { app.startStoryCreation() }
                }
            }
        }
        .mpKidNight($isNight)
        .onDisappear { if speakingID != nil { speech.stop() } }
    }

    private func select(_ item: MPVocabulary.CollectedWord) {
        MPHaptics.tap()
        selectedID = item.id
        shakes += 1
        speakingID = item.id
        speech.speak(item.word.term)
    }

    private func card(_ item: MPVocabulary.CollectedWord) -> some View {
        let isSpeaking = speakingID == item.id && speech.isSpeaking
        return HStack(alignment: .top, spacing: MPSpacing.md) {
            VStack(alignment: .leading, spacing: MPSpacing.xs) {
                Text(item.word.term).mpText(.page).foregroundStyle(ink.title)
                    .mpPenUnderline(isSpeaking, color: ink.action)
                    .accessibilityAddTraits(.isHeader)
                Text(item.word.meaning).mpText(.body).foregroundStyle(ink.title)
                if let sentence = item.sentence {
                    Text(marked(sentence, surface: item.word.surface))
                        .accessibilityLabel("Masalda: \(sentence)")
                }
                Text(item.storyTitle).mpText(.footnote).fontWeight(.bold).foregroundStyle(ink.muted)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)

            Button { listen(item, isSpeaking: isSpeaking) } label: {
                MPIcon("speaker.wave.2", size: MP.G.lg, weight: .semibold)
                    .foregroundStyle(ink.isNight ? MP.C.Meadow.ink : MPColor.textOnAction)
                    .frame(width: MPSize.minTouchKid, height: MPSize.minTouchKid)
                    .background(ink.action, in: Circle())
            }
            .buttonStyle(MPPressStyle())
            .accessibilityLabel(isSpeaking ? "Sesi durdur" : "\(item.word.term) kelimesini dinle")
        }
        .padding(MPSpacing.lg)
        .background(ink.isNight ? ink.card : MP.C.surfaceSunken,
                    in: RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous))
    }

    private func row(_ item: MPVocabulary.CollectedWord, isSelected: Bool) -> some View {
        Button {
            select(item)
            scroll.go()
        } label: {
            HStack(spacing: MPSpacing.md) {
                VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                    Text(item.word.term).mpText(.cardTitle).foregroundStyle(ink.title)
                    Text(item.word.meaning).mpText(.supporting).foregroundStyle(ink.muted)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                MPIcon("speaker.wave.2", size: MP.G.md, weight: .semibold).foregroundStyle(ink.action)
            }
            .padding(MPSpacing.md)
            .frame(maxWidth: .infinity, minHeight: MPSize.choiceRowKid, alignment: .leading)
            .background(ink.isNight ? ink.card : MP.C.surfaceSunken,
                        in: RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous)
                    .strokeBorder(isSelected ? ink.action : .clear, lineWidth: MP.E.width)
            }
        }
        .buttonStyle(MPPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Kelimeyi okur ve yukarıda açar")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// Kelimeyi, anlamını ve cümlesini okur ya da susturur. Okunurken altı çizilir.
    private func listen(_ item: MPVocabulary.CollectedWord, isSpeaking: Bool) {
        MPHaptics.tap()
        if isSpeaking {
            speech.stop()
            speakingID = nil
        } else {
            speakingID = item.id
            shakes += 1
            speech.speak(["\(item.word.term).", item.word.meaning, item.sentence]
                .compactMap { $0 }.joined(separator: " "))
        }
    }

    /// Masal cümlesi; kelime sayfadaki yazılışıyla kalın (renk tek başına
    /// bilgi taşımaz). Arama okuyucudakiyle aynı (`ReaderWords`).
    private func marked(_ sentence: String, surface: String) -> AttributedString {
        var out = AttributedString(sentence)
        out.font = MP.F.bodySM()
        out.foregroundColor = ink.muted
        if let range = out.range(of: surface, options: [.caseInsensitive], locale: Locale(identifier: "tr_TR")) {
            out[range].font = MP.F.bodySM(.bold)
            out[range].foregroundColor = ink.title
        }
        return out
    }

    private func close() {
        speech.stop()
        onClose()
    }
}
