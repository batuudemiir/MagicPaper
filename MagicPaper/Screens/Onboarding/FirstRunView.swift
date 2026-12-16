import SwiftUI
import StoryEngine
import OSLog

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.magicpaper.kids", category: "FirstRun")

/// İlk profil oluşunca bir kez: 10 · İlk masal.
///
/// Faz 8 (11 Kasım 2026): bildirim izni artık önce değil, ilk masal bitip okuyucu
/// kapanınca bir kez sorulur (`ReminderSheet`, `MPAppState.noteFirstFinishedStory`).
/// İlk masal "Bana sürpriz yap" yoluyla kurulur (çocuk için mod motor seçer).
struct FirstRunView: View {
    static let firstStoryIDKey = "mp_firstStoryID"

    let childName: String
    /// "Önce masal": ikinci düğme masalı geçer, ardından hesap oluşturma gelir.
    var beforeAccount = false
    /// Masal hazırsa okunacak masal; `nil` ise ana sayfaya dönülür.
    let onFinish: (Story?) -> Void
    let onSaveForLater: () -> Void

    @ObservedObject private var settings = MPSettingsStore.shared
    @ObservedObject private var profileManager = ProfileManager.shared

    private enum Step { case firstStory }
    @State private var step: Step = .firstStory
    @State private var story: Story?
    @State private var modeTitle: String?
    @State private var failed = false
    @State private var facts: PreparationFacts?
    @State private var failureReason: StoryFailureReason = .general

    var body: some View {
        ZStack {
            MPColor.backgroundKid.ignoresSafeArea()
            switch step {
            case .firstStory:
                if failed {
                    StoryCreationFailureView(onRetry: { failed = false; buildFirstStory() },
                                             onClose: { onFinish(nil) },
                                             reason: failureReason)
                } else {
                    StoryPreparationView(
                        childName: childName,
                        modeTitle: modeTitle,
                        story: story,
                        facts: facts,
                        onRead: { onFinish(story) },
                        onCancel: onSaveForLater,
                        title: "\(SeriesCopy.genitive(childName)) ilk masalı yazılıyor",
                        opensAutomatically: false,
                        laterTitle: beforeAccount ? FirstRunCopy.skip : "Sonra oku")
                    .transition(.opacity)
                }
            }
        }
        .animation(MP.M.gated(MP.M.base), value: step)
        .onAppear {
            // Yeni kurulum: hatırlatma ilk masal bitince sorulacak.
            settings.reminderAsked = false
            buildFirstStory()
        }
    }

    // MARK: 10

    private func buildFirstStory() {
        guard let profile = profileManager.currentProfile else { return onFinish(nil) }
        story = nil
        facts = nil
        Task {
            do {
                // Örtü yerine oturana kadar yazılmaz: sunum kayarken iş başlarsa takılır.
                try await Task.sleep(for: .seconds(StoryPreparationScript.composeDelay))
                let manager = StoryGenerationManager.shared
                let mode = try StoryChoiceSources.current.resolveMode(
                    strategy: .surprise, requested: nil, forAge: profile.age,
                    recent: manager.recentModes(for: profile))
                modeTitle = mode.shortTitle
                let built = try await manager.createStory(
                    for: profile, mode: mode, strategy: .surprise,
                    storyIdeaID: nil, companionID: nil)
                facts = .gather(story: built, profile: profile, family: nil, isFirstRun: true)
                UserDefaults.standard.set(built.id.uuidString, forKey: Self.firstStoryIDKey)
                story = built
            } catch {
                // §29: the detail goes to the log, never to the parent.
                logger.error("İlk masal kurulamadı: \(storyFailureDetail(error), privacy: .private)")
                failureReason = StoryFailureReason(error)
                failed = true
            }
        }
    }
}

enum FirstRunCopy {
    /// "Önce masal"da okumadan hesap oluşturmaya geçer; masal Kitaplık'ta kalır.
    static let skip = "Şimdilik geç"
}

/// 09 · Bildirim izni ön ekranı.
struct ReminderPrePrompt: View {
    let asking: Bool
    let onRemind: (Int, Int) -> Void
    let onLater: () -> Void

    private static let times: [(hour: Int, minute: Int)] = [(19, 30), (20, 0), (20, 30), (21, 0)]
    @State private var selected = 2

    var body: some View {
        VStack(spacing: MPSpacing.xl) {
            Spacer(minLength: MPSpacing.lg)
            MascotImage(mascot: .sleepy, width: 170)
                .background(Circle().fill(MPWorldTone.yellow.soft).frame(width: 190, height: 170).offset(y: 14))
                .accessibilityHidden(true)
            VStack(spacing: MPSpacing.md) {
                Text("Masal saatini hatırlatalım mı?")
                    .mpText(.page).foregroundStyle(MPColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Her akşam aynı saatte bir masal, uyku öncesi rutininizin parçası olsun. Seçtiğin saatte tek bir hatırlatma; başka bildirim göndermeyiz.")
                    .mpText(.body).foregroundStyle(MPColor.textSecondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)

            MPFlowLayout(spacing: MPSpacing.sm) {
                ForEach(Self.times.indices, id: \.self) { index in
                    let time = Self.times[index]
                    MPChip(title: MPReminder.clockLabel(hour: time.hour, minute: time.minute),
                           isSelected: selected == index) {
                        MPHaptics.selection()
                        selected = index
                    }
                }
            }

            VStack(spacing: MPSpacing.sm) {
                MPButton(title: "Hatırlat", fullWidth: true, isLoading: asking) {
                    let time = Self.times[selected]
                    onRemind(time.hour, time.minute)
                }
                MPButton(title: "Şimdi değil", kind: .secondary, fullWidth: true, action: onLater)
                    .disabled(asking)
            }
            .padding(.horizontal, MPSpacing.lg)

            Spacer(minLength: MPSpacing.lg)
            Text("İzni sonra Ebeveyn bölümünden değiştirebilirsin.")
                .mpText(.footnote).fontWeight(.regular)
                .foregroundStyle(MPColor.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, MPSpacing.xl)
        .padding(.bottom, MPSpacing.lg)
    }
}

/// Masal saati hatırlatması, ilk biten masaldan sonra sheet olarak (Faz 8): önce
/// değer görüldü, sonra izin. Sistem izni yalnızca "Hatırlat"ta istenir.
struct ReminderSheet: View {
    let childName: String
    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var settings = MPSettingsStore.shared
    @State private var asking = false

    var body: some View {
        ReminderPrePrompt(asking: asking, onRemind: remind, onLater: later)
            .background(MPColor.backgroundKid.ignoresSafeArea())
            .mpSheet(.full)
    }

    private func remind(hour: Int, minute: Int) {
        asking = true
        Task {
            let result = await MPReminder.enable(hour: hour, minute: minute, childName: childName)
            settings.reminderHour = hour
            settings.reminderMinute = minute
            settings.reminder = (result == .scheduled)
            asking = false
            app.router.sheet = nil
        }
    }

    private func later() {
        settings.reminder = false
        MPReminder.disable()
        app.router.sheet = nil
    }
}
