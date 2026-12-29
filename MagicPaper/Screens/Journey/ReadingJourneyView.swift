import SwiftUI

/// Menü → Okuma yolculuğum (karar: 26 Aralık 2026, Batuhan; taslağı onayladı).
///
/// Tepede haftanın yedi evi (`JourneyStreet`), altında söz, tek ana düğme, yıldızlar,
/// yeni kelimeler ve rozetler. Dakika, sayaç ve sonraki kata ilerleme yok.
/// Kurallar `ReadingJourney`.
struct ReadingJourneyView: View {
    let profile: UserProfile

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var streak = MPStreak.shared
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var journey: ReadingJourney?
    @State private var isNight = KidNight.isNight()
    /// Bugünün evi kaç kez yandı.
    @State private var lit = 0

    private static let scene: CGFloat = 116

    var body: some View {
        HillPaperPage(sky: .kid(MP.C.Pages.journey, isNight: isNight, scene: Self.scene),
                      sceneHeight: Self.scene, apron: 34, rises: true) {
            HillPageHeader(title: "Okuma yolculuğum", isNight: isNight) { app.router.closeKidPage() }
        } scene: { stage in
            if let journey {
                JourneyStreet(days: journey.days, isFirst: journey.isBeforeFirstStory, stage: stage,
                              isNight: isNight, lit: lit)
            }
        } content: {
            if let journey {
                HillWords(title: journey.streetTitle, note: journey.streetNote) { mainButton(journey) }
                // Büyük yazıda günler okunur bir liste olarak da durur; sahnedeki harfler küçük kalır.
                if typeSize.isAccessibilitySize { weekList(journey) }
                VStack(spacing: MPSpacing.md) {
                    if !journey.isBeforeFirstStory { stars(journey) }
                    wordsRow(journey)
                    if !journey.isBeforeFirstStory { badgeRow(journey) }
                }
            }
        }
        .mpKidNight($isNight)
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
        lit += 1
        MPHaptics.success()
        if !isNight { MPSound.play(.earned) }
    }

    @ViewBuilder
    private func mainButton(_ journey: ReadingJourney) -> some View {
        if journey.isBeforeFirstStory {
            HillMainButton(title: "Masal yaz") { app.startStoryCreation() }
        } else if journey.hasReadToday {
            HillMainButton(title: "Yeni masal yaz") { app.startStoryCreation() }
        } else {
            HillMainButton(title: "Bugünün masalını oku") { app.openTonight() }
        }
    }

    private func weekList(_ journey: ReadingJourney) -> some View {
        VStack(alignment: .leading, spacing: MPSpacing.sm) {
            ForEach(Array(journey.days.enumerated()), id: \.offset) { _, day in
                Text("\(day.fullName): \(day.read ? "okundu" : day.isFuture ? "sırada" : day.isToday ? "bugün" : "uyudu")")
                    .mpText(.body).foregroundStyle(HomeInk(isNight: isNight).title)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // Aynısı evlerin etiketinde.
        .accessibilityHidden(true)
    }

    /// Yalnızca bugünkü kat; bir sonrakine ilerleme yok.
    private func stars(_ journey: ReadingJourney) -> some View {
        let ink = HomeInk(isNight: isNight)
        return HStack(spacing: MPSpacing.md) {
            MPStarLevelArt(level: journey.level, size: MPSize.iconTile)
            VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                Text("\(journey.stars) yıldız").mpText(.cardTitle).foregroundStyle(ink.title)
                if let level = journey.level {
                    Text(level.title).mpText(.supporting).foregroundStyle(ink.muted)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(MPSpacing.md)
        .frame(minHeight: MPSize.choiceRowKid)
        .background(isNight ? ink.card : MP.C.surfaceSunken, in: RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func wordsRow(_ journey: ReadingJourney) -> some View {
        HomeListRow(systemImage: "textformat", tone: .mint, title: "Yeni kelimelerim",
                    subtitle: journey.wordCount == 0 ? "Okudukça burada toplanır"
                        : "Bu hafta \(journey.wordCount) kelime: \(journey.words.joined(separator: ", "))",
                    hint: "Yeni kelimelerimi açar") {
            MPHaptics.tap()
            app.router.openKidPage(.newWords(profile.id))
        }
    }

    private func badgeRow(_ journey: ReadingJourney) -> some View {
        HomeListRow(systemImage: journey.lastBadge?.icon ?? "rosette", tone: journey.lastBadge?.tone ?? .yellow,
                    title: "Rozetlerim",
                    subtitle: journey.lastBadge.map { "Son rozetim: \($0.title)" } ?? "Bir masal okuyunca ilk rozetin açılır.",
                    hint: "Rozetlerimi açar") {
            MPHaptics.tap()
            app.router.openKidPage(.badges(profile.id))
        }
    }
}
