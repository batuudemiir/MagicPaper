import SwiftUI

/// Haftam (karar: 30 Aralık 2026, Batuhan: "make simple"; eski adı Okuma yolculuğum).
/// Tek iş: bu hafta hangi akşamlar okundu. Yedi ev ve tek düğme; yıldızlar, kelimeler ve
/// rozetler Profil'de. Dakika, sayaç ve sonraki kata ilerleme yok. Kurallar `ReadingJourney`.
struct ReadingJourneyView: View {
    let profile: UserProfile

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var streak = MPStreak.shared
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @Environment(\.dynamicTypeSize) private var typeSize
    private let ink = HomeInk.day
    @State private var journey: ReadingJourney?
    /// Dokunulan evin söylediği.
    @State private var said: String?
    /// Bugünün evi kaç kez yandı.
    @State private var lit = 0

    var body: some View {
        KidPlainPage(title: "Haftam", spacing: MPSpacing.xxxl) { app.router.closeKidPage() } content: {
            if let journey {
                // Dokununca söz değişir, evler yerinden oynamaz.
                HillWords(title: journey.streetTitle, note: said ?? journey.streetNote ?? " ")
                    .padding(.top, MPSpacing.xxl)
                WeekHouses(days: journey.days, lit: lit) { day in
                    withAnimation(MP.M.gated(MP.M.easeOut)) { said = "\(day.talk.title): \(day.talk.note)" }
                }
                mainButton(journey)
                // Büyük yazıda günler okunur bir liste olarak da durur; evlerin altındaki harfler küçük kalır.
                if typeSize.isAccessibilitySize { weekList(journey) }
            }
        }
        .task(id: profile.id) { refresh() }
        .onChange(of: streak.readDays) { _, _ in refresh() }
        .onChange(of: storyManager.stories) { _, _ in refresh() }
        .onChange(of: app.readerStory == nil) { _, _ in refresh() }
    }

    /// Okuyucu açıkken beklenir: ışık, çocuk sayfaya dönünce yanar.
    private func refresh() {
        guard app.readerStory == nil else { return }
        let new = ReadingJourney.live(for: profile)
        let lights = journey.map { !$0.hasReadToday && new.hasReadToday } ?? false
        journey = new
        guard lights else { return }
        said = nil
        lit += 1
        MPHaptics.success()
        MPSound.play(.earned)
    }

    /// Bugün okunduysa yapılacak iş yoktur, düğme de yok.
    @ViewBuilder
    private func mainButton(_ journey: ReadingJourney) -> some View {
        if journey.isBeforeFirstStory {
            HillMainButton(title: "Masal yaz") { app.startStoryCreation() }
        } else if !journey.hasReadToday {
            HillMainButton(title: "Bu akşamın masalını oku") { app.openTonight() }
        }
    }

    private func weekList(_ journey: ReadingJourney) -> some View {
        VStack(alignment: .leading, spacing: MPSpacing.sm) {
            ForEach(Array(journey.days.enumerated()), id: \.offset) { _, day in
                Text("\(day.fullName): \(day.read ? "okundu" : day.isFuture ? "sırada" : day.isToday ? "bugün" : "uyudu")")
                    .mpText(.body).foregroundStyle(ink.title)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // Aynısı evlerin etiketinde.
        .accessibilityHidden(true)
    }
}
