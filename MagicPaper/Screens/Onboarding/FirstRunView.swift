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
    /// Karşılamada seçilen arkadaş; `nil` ise motor seçer.
    var companionID: String?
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
                        title: "\(SeriesCopy.genitive(childName)) ilk masalı yazılıyor",
                        companionID: companionID)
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
                let source = StoryChoiceSources.current
                // Arkadaş seçildiyse paket okunmadan modu bilinmez.
                if companionID != nil { await source.waitUntilReady() }
                let plan = try FirstStoryFriends.plan(companionID: companionID, age: profile.age,
                                                      recent: manager.recentModes(for: profile), source: source)
                modeTitle = plan.mode.shortTitle
                let built = try await manager.createStory(
                    for: profile, mode: plan.mode, strategy: .surprise,
                    storyIdeaID: nil, companionID: plan.companionID)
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

/// 09 · Bildirim izni ön ekranı: ilk açılışın dünyası geceyle kapanır (23 Aralık
/// 2026). Ragi tepede uyur, ay seçilen saate göre yolunda yükselir. Gece sessiz.
struct ReminderPrePrompt: View {
    let asking: Bool
    let onRemind: (Int, Int) -> Void
    let onLater: () -> Void

    private static let times: [(hour: Int, minute: Int)] = [(19, 30), (20, 0), (20, 30), (21, 0)]
    /// Tepenin en üst noktası, sahnenin yüksekliğine oran.
    private static let hillTop: CGFloat = 0.42

    @State private var selected = 2
    @State private var risen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.dynamicTypeSize) private var typeSize

    private var still: Bool { reduceMotion || holdsStill }

    var body: some View {
        GeometryReader { outer in
            let insets = outer.safeAreaInsets
            GeometryReader { full in
                let top = full.size.height * (typeSize.isAccessibilitySize ? 0.2 : Self.hillTop)
                ZStack(alignment: .top) {
                    HillWorld(top: top, turn: 0, sky: MP.C.introNight, hill: MP.C.World.hillNight,
                              night: true, lively: !still)
                    if !typeSize.isAccessibilitySize { sky(size: full.size, top: top) }
                    ScrollView(showsIndicators: false) {
                        form
                            .padding(.horizontal, MP.S.x6)
                            .padding(.top, top + MP.S.x8)
                            .padding(.bottom, max(insets.bottom, MP.S.x4) + MP.S.x2)
                            .frame(maxWidth: 560)
                            .frame(maxWidth: .infinity, minHeight: full.size.height, alignment: .top)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
            }
            .ignoresSafeArea()
        }
        .onAppear {
            guard !still else { risen = true; return }
            withAnimation(MP.M.Hill.roll.delay(0.3)) { risen = true }
        }
    }

    /// Ay kesik çizgili bir yayda durur; geç saat daha yukarıdadır.
    private func sky(size: CGSize, top: CGFloat) -> some View {
        let radius = size.width * 0.4
        let center = CGPoint(x: size.width / 2, y: top - size.height * 0.03)
        let moon = min(size.width * 0.17, 72)
        let step = (Double(selected) + 0.6) / 3.8
        // 180 solda ufuk, 270 tepe noktası.
        let angle = 180 + 90 * step - (risen ? 0 : 60)
        let ragi = min(size.width * 0.42, size.height * 0.2)
        return ZStack(alignment: .topLeading) {
            Path { $0.addArc(center: center, radius: radius, startAngle: .degrees(184), endAngle: .degrees(356), clockwise: false) }
                .stroke(MP.C.World.cloud, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [1, 9]))
            IntroMoon(diameter: moon)
                .rotationEffect(.degrees(-angle - 14))
                .offset(x: radius)
                .rotationEffect(.degrees(angle))
                .position(center)
            MascotImage(mascot: .sleeping, width: ragi)
                .frame(width: ragi, height: ragi / 0.87, alignment: .bottom)
                .position(x: size.width / 2, y: top + MP.S.x2 - ragi / 0.87 / 2)
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var form: some View {
        VStack(spacing: MP.S.x5) {
            VStack(spacing: MP.S.x2) {
                Text("Akşam masalı kaçta?")
                    .mpText(.page)
                    .accessibilityAddTraits(.isHeader)
                Text("Seçtiğin saatte tek bir hatırlatma gelir. Başka bildirim yok.")
                    .mpText(.body)
            }
            .foregroundStyle(MP.C.introPaper)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)

            MPFlowLayout(spacing: MP.S.x2) {
                ForEach(Self.times.indices, id: \.self) { index in
                    let time = Self.times[index]
                    MPChip(title: MPReminder.clockLabel(hour: time.hour, minute: time.minute),
                           isSelected: selected == index, style: .night, height: MPSize.chipHeightKid) {
                        guard selected != index else { return }
                        MPHaptics.selection()
                        withAnimation(still ? MP.M.base : MP.M.Hill.settle) { selected = index }
                    }
                }
            }

            // "Şimdi değil" aynı boyda: izin istenir, zorlanmaz.
            VStack(spacing: MP.S.x4) {
                MPButton(title: "Hatırlat", kind: .onColor, size: .hero, fullWidth: true, isLoading: asking, chunky: true) {
                    let time = Self.times[selected]
                    onRemind(time.hour, time.minute)
                }
                MPButton(title: "Şimdi değil", kind: .secondary, size: .hero, fullWidth: true, action: onLater)
                    .disabled(asking)
            }

            Text("İzni sonra Ebeveyn bölümünden değiştirebilirsin.")
                .mpText(.footnote).fontWeight(.regular)
                .foregroundStyle(MP.C.introPaper)
                .multilineTextAlignment(.center)
        }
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
            .background(MP.C.introNight.ignoresSafeArea())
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
