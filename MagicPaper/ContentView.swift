import StoryEngine
import SwiftUI

/// Kök ekran (FAZ 17, Pastel Masal).
///
/// Çocuk kökü: dört sekme ve "Masal yaz". Ebeveyn odası üstüne açılır, tek
/// sayfa "Büyükler için" (29); Güvenlik (31) ve Ayarlar (32) oradan itilir. Odaya
/// yalnızca kapıdan girilir (Profil > Büyükler için); uygulama arka plana gidince
/// oda kapanır. Harita: `docs/SAYFA_MIMARISI.md`.
struct ContentView: View {
    @StateObject private var app = MPAppState()
    @StateObject private var settings = MPSettingsStore.shared
    @ObservedObject private var profileManager = ProfileManager.shared
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @ObservedObject private var subscriptionManager = SubscriptionManager.shared
    @ObservedObject private var account = AccountService.shared
    /// Widget, Live Activity ve Siri'nin açtığı yer (FAZ 19).
    @ObservedObject private var surfaceRouter = MPSurfaceRouter.shared
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    /// Masal yaz dairesinden masal yazma ekranına yakınlaşma.
    @Namespace private var createZoom
    /// Kitaplıktaki kapaktan okuyucuya yakınlaşma (Faz 13).
    @Namespace private var readerZoom
    /// Masal yazma ekranı Masal yaz dairesinden mi açıldı. Başka yerden
    /// (ana sayfa kartları) açılınca daireden büyümez.
    @State private var createFromBar = false
    /// "Masal yaz" dairesinin sıçrayışı: nereden başladığı ve oynadığı an.
    @State private var createFrame = CGRect.zero
    @State private var isLeaping = false
    /// Kitaplık sekmesinin yeri ve oraya varan kitaplar: masal sonunun dönüşü.
    @State private var libraryFrame = CGRect.zero
    @State private var libraryArrivals = 0
    /// Yazma ekranı sıçrayıştan doğdu: açılışta mor perde solar.
    @State private var createdByLeap = false
    /// 09 + 10: ilk profil oluştuktan sonra bir kez.
    @State private var firstRun: FirstRunName?
    /// İlk masal hazırsa, kapak kapandıktan sonra okunur.
    @State private var firstStory: Story?
    @State private var savedFirstStoryForLater = false
    /// Kapanan ilk masal kapağı "önce masal" sırasındaydı.
    @State private var firstRunBeforeAccount = false
    @AppStorage("mp_hasOpenedStoryCreation") private var hasOpenedStoryCreation = false
    /// Masal yazma açılırken kitaplıktaki masal sayısı: yeni masal yazıldıysa
    /// kapanınca Kitaplık açılır (9 Aralık incelemesi: yazılan masal görünmüyordu).
    @State private var storyCountWhenCreationOpened = 0
    /// Okuyucuda en son açılan masal; kapanınca ayracı iner.
    @State private var lastRead: UUID?

    var body: some View {
        content
            .mpReaderZoom(reduceMotion ? nil : readerZoom)
            .mpMeasuresWindowButtons()
            .ignoresSafeArea(.keyboard)
            .environmentObject(app)
            .environmentObject(settings)
            .mpToast($app.toast)
            .task(id: profileManager.currentProfile.map { "\($0.id) \($0.age)" }) {
                // Masal yazma adımlarının cevapları, çocuk daha dokunmadan.
                guard let profile = profileManager.currentProfile else { return }
                OfflineStoryService.shared.currentSafety = profile.effectiveSafety
                await OfflineStoryService.shared.warmChoices(forAge: profile.age)
            }
            .task {
                // İçerik akışı (FAZ 15): yeni günün masalı yeniden başlatmadan gelir.
                await RemoteContentService.shared.refresh()
            }
            .task {
                // E4: eski kurulumda ebeveynin kitap karakteri, kahramanı olmayan
                // çocukların kahramanı olur. Bir kez; var olan kahramana dokunmaz.
                await HeroIdentityMigration().run(profileIDs: profileManager.profiles.map(\.id))
            }
            #if DEBUG
            .onAppear {
                if let tab = MPDebugLaunch.startTab { app.router.tab = tab }
                if MPDebugLaunch.startsInParent { app.router.unlockParent() }
                switch MPDebugLaunch.parentTab {
                case .settings: app.router.parentRoute = .settings
                case .overview, nil: break
                }
                if let route = MPDebugLaunch.parentRoute { app.router.parentRoute = route }
                if MPDebugLaunch.opensPaywall { app.openPaywall() }
                if MPDebugLaunch.opensAvatarPicker, let id = profileManager.currentProfile?.id {
                    app.router.tab = .corner
                    app.avatarPickerProfileID = id
                }
                if MPDebugLaunch.opensMenu { app.router.sheet = .menu }
                if MPDebugLaunch.opensJourney, let id = profileManager.currentProfile?.id {
                    app.router.openKidPage(.journey(id))
                }
                if let page = MPDebugLaunch.kidPage, let id = profileManager.currentProfile?.id {
                    let route: MPKidRoute? = switch page {
                    case "badges": .badges(id)
                    case "stickers": .stickers(id)
                    case "newWords": .newWords(id)
                    case "storyMap": .storyMap(id)
                    case "family": .familyCharacters(id)
                    case "decor": .decor(id)
                    default: nil
                    }
                    if let route { app.router.openKidPage(route) }
                }
            }
            #endif
            .task {
                // Akış 1: ilk profil oluşturulduysa ana sayfada karşılama toast'ı.
                if let name = MPWelcome.consume() {
                    firstRun = FirstRunName(name: name)
                }
                // "Önce masal" (Batuhan, 15 Aralık 2026): seçim sorulmaz, çocuğun
                // adıyla rastgele bir masal yazılır; ebeveyn okur ya da geçer,
                // sonra hesap oluşturma gelir.
                if MPFeatures.storyBeforeAccount && MPWelcome.consumeFirstStory(),
                   let child = profileManager.currentProfile {
                    firstRun = FirstRunName(name: child.name, beforeAccount: true)
                } else if MPWelcome.consumeContinue() {
                    // İlk masalın sonundaki "Bir masal daha" girişten sonra sürer.
                    app.startStoryCreation()
                }
                // Hatırlatma planı iOS'ta kalıcı ama izin Sistem Ayarları'ndan geri
                // alınabilir; ayrıca aktif çocuk değişmiş olabilir ve bildirimde
                // onun adı yazıyor. Her açılışta plan gerçeğe göre yenilenir.
                settings.reminder = await MPReminder.resync(
                    enabled: settings.reminder,
                    hour: settings.reminderHour,
                    minute: settings.reminderMinute,
                    childName: profileManager.currentProfile?.name
                )
            }
            // The reading ledger belongs to the child (MPStreak): open the active
            // child's, and switch when the parent switches profiles.
            .onChange(of: profileManager.currentProfile?.id, initial: true) { previous, id in
                // Yalnızca çocuk gerçekten değişince: ilk çağrıda (initial) önceki
                // çocuk yok. Açılışta itilmiş sayfayı silmesin (24 Kasım 2026: ekran
                // turunda menü sayfaları bu yüzden ana sayfa olarak çekiliyordu).
                if previous != id { app.router.closePagesOfPreviousChild() }
                MPStreak.shared.activate(profileID: id)
            // İçerik güvenliği: her çocuk en korumacı ayarla okur (`effectiveSafety`).
            OfflineStoryService.shared.currentSafety = profileManager.currentProfile?.effectiveSafety
                // A series episode whose day has come opens here (FAZ 13); no
                // notification announces it.
                if let id { SeriesManager.shared.refreshUnlocks(for: id) }
                DailyStoryManager.shared.refreshForToday()
                // Widget'lar o an seçili çocuğu gösterir (FAZ 19).
                MPSurfaceSync.refresh()
            }
            // Ebeveyn modu oturumluk: uygulama arka plana gidince çocuk moduna döner.
            .onChange(of: scenePhase) { _, phase in
                if phase == .background {
                    app.router.enterChildMode()
                    app.router.doorClosed()
                    RemoteContentService.scheduleBackgroundRefresh()
                    MPSurfaceSync.refresh()
                }
                if phase == .active, let id = profileManager.currentProfile?.id {
                    SeriesManager.shared.refreshUnlocks(for: id)
                }
                if phase == .active {
                    // Gün dönmüş olabilir; akış yarım saatte bir yoklanır.
                    DailyStoryManager.shared.refreshForToday()
                    Task { await RemoteContentService.shared.refreshIfDue() }
                }
            }
            // Aile daveti bağlantısı (FAZ 18): kapıdan geçip Aile üyeleri'nde açılır.
            .onChange(of: account.pendingInviteCode, initial: true) { _, code in
                guard code != nil else { return }
                if app.router.isParentMode { app.router.parentRoute = .familyMembers } else { app.router.requestParentMode() }
            }
            .onChange(of: app.router.isParentMode) { _, parent in
                if parent && account.pendingInviteCode != nil { app.router.parentRoute = .familyMembers }
            }
            // Widget, Live Activity ve Siri (FAZ 19): uygulama kök ekrana
            // varınca işlenir; giriş ya da profil seçimi sırasında bekler.
            .onChange(of: surfaceRouter.pending, initial: true) { _, link in
                guard let link else { return }
                surfaceRouter.pending = nil
                app.open(link, childID: profileManager.currentProfile?.id)
            }
            .sheet(item: $app.router.sheet, onDismiss: { app.router.runAfterSheet() }) { route in
                sheetContent(route).environmentObject(app)
            }
            .fullScreenCover(item: $app.sleepSession, onDismiss: { MPSurfaceSync.refresh() }) { session in
                SleepModeView(session: session).environmentObject(app)
            }
            .sheet(isPresented: $app.showBedtimeSheet, onDismiss: { app.runBedtimeChoice() }) {
                BedtimeStorySheet(resumeStory: MPTonightSource.current().resumeStory,
                                  canListen: MPFeatures.sleepMode && MPTonightSource.sleepSession() != nil) { choice in
                    app.pendingBedtimeChoice = choice
                }
            }
            .fullScreenCover(isPresented: $app.showStoryCreation, onDismiss: {
                app.creationPreset = nil
                app.creationFamilyID = nil
                app.creationFriendID = nil
                createFromBar = false
                createdByLeap = false
                app.creationZoomID = nil
                if app.router.tab == .gunluk, storyManager.stories.count > storyCountWhenCreationOpened {
                    app.router.kidPaths[app.router.tab] = []
                    app.router.tab = .library
                }
                app.runAfterReader()
            }) {
                StoryCreationFlow(preset: app.creationPreset, family: app.creationFamilyID, friend: app.creationFriendID).environmentObject(app).environmentObject(settings)
                    .overlay { if createdByLeap { CreateLeapCurtain() } }
                    .mpZoomDestination(app.creationZoomID ?? KidTabBar.createZoomID, in: creationZoom)
            }
            .sheet(item: $app.actionsStory, onDismiss: {
                if let next = app.pendingRead {
                    app.pendingRead = nil
                    app.read(next.story, fromStart: next.startPage == 0)
                }
            }) { story in
                StoryActionsSheet(story: story) { chosen, fromStart in
                    app.pendingRead = (chosen, fromStart ? 0 : nil)
                }
                .environmentObject(app)
            }
            .fullScreenCover(item: $app.readerStory, onDismiss: {
                app.readerStartPage = nil
                app.readerZoomID = nil
                app.readerCoverID = nil
                app.bookmark = lastRead.map { MPAppState.Bookmark(storyID: $0) }
                MPSurfaceSync.refresh()
                app.runAfterReader()
            }) { story in
                StoryReaderView(story: story, startingPage: app.readerStartPage,
                                opensFromCover: app.readerZoomID == story.id || app.readerCoverID == story.id)
                    .environmentObject(app).environmentObject(settings)
                    .onAppear { lastRead = story.id }
                    .mpZoomDestination(story.id.uuidString,
                                       in: app.readerZoomID == story.id && !reduceMotion ? readerZoom : nil)
            }
            .fullScreenCover(isPresented: $app.showPaywall, onDismiss: { app.paywallDismissed() }) {
                PaywallView().environmentObject(app)
            }
            .fullScreenCover(isPresented: $app.router.showGate, onDismiss: { app.router.gateDismissed() }) {
                ParentalGateView(entersRoom: app.router.gateIsRoomEntry,
                                 card: app.router.gateFromCard ? app.router.doorCardFrame : nil,
                                 onSuccess: passGate, onCancel: cancelGate)
                    // Karttan büyüyen kapının arkasında Profil görünür.
                    .presentationBackground(app.router.gateFromCard ? Color.clear : MP.C.Room.night)
            }
            .onChange(of: app.showStoryCreation) { _, isOpen in
                if isOpen {
                    hasOpenedStoryCreation = true
                    storyCountWhenCreationOpened = storyManager.stories.count
                }
            }
            .fullScreenCover(item: $firstRun, onDismiss: {
                let beforeAccount = firstRunBeforeAccount
                firstRunBeforeAccount = false
                if let story = firstStory {
                    firstStory = nil
                    // Okuyucu nerede kapanırsa kapansın hesap oluşturma gelir.
                    app.signInAfterReader = beforeAccount
                    app.read(story, fromStart: true)
                } else if beforeAccount {
                    savedFirstStoryForLater = false
                    MPWelcome.markFirstStoryDone()
                } else if savedFirstStoryForLater {
                    savedFirstStoryForLater = false
                    app.showToast("İlk masalın Kitaplık’a kaydedildi.", symbol: "book")
                }
            }) { run in
                FirstRunView(childName: run.name, beforeAccount: run.beforeAccount, onFinish: { story in
                    firstRunBeforeAccount = run.beforeAccount
                    firstStory = story
                    firstRun = nil
                }, onSaveForLater: {
                    firstRunBeforeAccount = run.beforeAccount
                    savedFirstStoryForLater = true
                    firstRun = nil
                })
            }
            .fullScreenCover(isPresented: $app.router.showProfileAdd) {
                ProfileCreationView(mode: .addAnother) { name in
                    app.showToast("\(name) eklendi", symbol: "sparkles")
                }
            }
    }

    // MARK: - Sekme içeriği

    /// Uygulama çocuğundur; ebeveyn alanı üstüne açılan bir odadır (karar: 7 Kasım
    /// 2026, `docs/SAYFA_MIMARISI.md`). Çocuk kökü hep canlı: oda kapanınca açık
    /// sekme ve sayfa yerinde durur. Oda açıkken çocuk kökü dokunmaya ve
    /// VoiceOver'a kapalı. Sunumlar (`body`) iki alanın da üstüne açılabilsin diye
    /// oda bir `fullScreenCover` değil.
    private var content: some View {
        ZStack {
            kidRoot
                .allowsHitTesting(!app.router.isParentMode)
                .accessibilityHidden(app.router.isParentMode)

            if app.router.isParentMode {
                parentRoot
                    .accessibilityElement(children: .contain)
                    .accessibilityAddTraits(.isModal)
                    .overlay { if app.router.enteredThroughLight { ParentLightCurtain() } }
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom))
                    .zIndex(1)
            }

            if app.router.closingDoor {
                ParentDoorClosing(card: app.router.tab == .corner ? app.router.doorCardFrame : .zero,
                                  onCovered: leaveBehindLight, onDone: { app.router.doorClosed() })
                    .zIndex(4)
            }

            // Profilini düzenle: tam sayfa, alt çubuğun da üstünde (26 Aralık 2026).
            if !app.router.isParentMode,
               let id = app.avatarPickerProfileID,
               let profile = profileManager.profiles.first(where: { $0.id == id }) {
                ProfileAvatarPage(profile: profile) {
                    app.avatarInFlight = false
                    app.avatarPickerProfileID = nil
                }
                    .zIndex(2)
            }

            if isLeaping {
                CreateLeapView(from: createFrame, onDone: openAfterLeap).zIndex(3)
            }

            if let flight = app.endingFlight {
                EndingFlightView(flight: flight, target: libraryFrame, onLand: {
                    libraryArrivals += 1
                    MPHaptics.selection()
                    MPSound.play(.twinkle)
                }, onDone: { app.endingFlight = nil })
                .zIndex(3)
            }
        }
        .onChange(of: app.router.isParentMode) { _, isParent in
            if isParent {
                app.avatarPickerProfileID = nil
                app.avatarInFlight = false
            }
        }
        .animation(reduceMotion ? MP.M.easeOut : MP.M.base, value: app.router.isParentMode)
    }

    /// Yazma ekranı alt çubuğun dairesinden ya da ana sayfadaki mod karosundan büyür.
    private var creationZoom: Namespace.ID? {
        if reduceMotion { return nil }
        if app.creationZoomID != nil { return readerZoom }
        return createFromBar ? createZoom : nil
    }

    private var tabTransition: AnyTransition {
        reduceMotion ? .opacity : .opacity.combined(with: .offset(y: MP.S.x3))
    }

    private var kidRoot: some View {
        ZStack(alignment: .bottom) {
            MPColor.backgroundKid.ignoresSafeArea()

            customKidTabs
        }
    }

    private var customKidTabs: some View {
        // Sekmeler yumuşak bir kayma ve solmayla değişir; Reduce Motion'da
        // yalnızca solma.
        ZStack {
            switch app.router.tab {
            case .home:    KidTabStack(router: app.router, tab: .home) { HomeView() }.transition(tabTransition)
            case .gunluk:  GunlukView().transition(tabTransition)
            case .library: KidTabStack(router: app.router, tab: .library) { LibraryView() }.transition(tabTransition)
            case .corner:  KidTabStack(router: app.router, tab: .corner) { KidCornerView() }.transition(tabTransition)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(reduceMotion ? MP.M.easeOut : MP.M.base, value: app.router.tab)
        .mpFloatingBar {
            KidTabBar(
                selection: Binding(get: { app.router.tab.kidTab }, set: selectKidTab),
                onCreate: createFromTabBar,
                zoom: createZoom,
                showsCreateLabel: !hasOpenedStoryCreation,
                onCreateFrame: { createFrame = $0 },
                hidesCreate: isLeaping,
                onLibraryFrame: { libraryFrame = $0 },
                libraryArrivals: libraryArrivals
            )
        }
    }

    /// "Masal yaz": daire sıçrar, düştüğü yerden dünyanın göğü olur (karar: 23
    /// Aralık 2026, Batuhan). Hareketi Azalt'ta ve VoiceOver'da olağan açılış.
    private func createFromTabBar() {
        guard !isLeaping else { return }
        guard !reduceMotion, !voiceOver, createFrame != .zero, app.opensStoryCreation else {
            createFromBar = true
            app.startStoryCreation()
            return
        }
        MPHaptics.selection()
        isLeaping = true
    }

    /// Ekran bütünüyle mor: yazma ekranı kayarak değil, yerinde açılır.
    private func openAfterLeap() {
        createdByLeap = true
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { app.startStoryCreation() }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.5))
            isLeaping = false
        }
    }

    /// Kapı geçildi. Ekran ışıkla doluyken oda kayarak değil, yerinde açılır.
    private func passGate() {
        guard app.router.gateIsRoomEntry, !reduceMotion else { return app.router.gateSucceeded() }
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { app.router.gateSucceeded(throughLight: true) }
    }

    /// Karttan açılan kapı karta kendisi küçüldü; ekran ayrıca kaymaz.
    private func cancelGate() {
        var still = Transaction()
        still.disablesAnimations = app.router.gateFromCard
        withTransaction(still) { app.router.showGate = false }
    }

    /// Kapanan kapının ışığı ekranı kapladı: oda arkasında, kaymadan kapanır.
    private func leaveBehindLight() {
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { app.router.enterChildMode() }
    }

    /// Seçili sekmeye yeniden dokunmak sayfayı başa alır.
    private func selectKidTab(_ next: KidTab) {
        guard MPTab(next) != app.router.tab else { app.router.reselectTab(); return }
        MPHaptics.selection()
        app.router.tab = MPTab(next)
    }

    /// Ebeveyn odası tek sayfa (14 Kasım 2026): "Büyükler için". Güvenlik ve
    /// Ayarlar oradan itilen alt sayfalar; sekme çubuğu yok.
    private var parentRoot: some View {
        ParentTabStack(router: app.router, tab: .overview) { ParentOverviewView() }
    }

    // MARK: - Sheet'ler

    @ViewBuilder
    private func sheetContent(_ route: MPSheetRoute) -> some View {
        switch route {
        case .interests(let id):
            if let profile = profileManager.profiles.first(where: { $0.id == id }) {
                InterestsEditorSheet(profile: profile)
            }
        case .signOut:
            AccountSignOutSheet(onClose: { app.router.sheet = nil })
        case .reminder:
            ReminderSheet(childName: profileManager.currentProfile?.name ?? "")
        case .locked(let capability):
            MPLockedSheet(capability: capability)
        case .menu:
            KidMenuSheet()
        case .news:
            HomeNewsSheet()
        }
    }
}

#Preview {
    ContentView()
}

// MARK: - Sekme yığınları

/// Çocuk sekmesinin kendi yığını (7 Kasım 2026): alt sayfalar push ile açılır,
/// alt çubuk görünür kalır, sekme değişince yol korunur (SCREENS.md, HIG). Masallar
/// kendi yığınını `GunlukRoute` ile kurar.
private struct KidTabStack<Root: View>: View {
    @ObservedObject var router: MPRouter
    let tab: MPTab
    @ViewBuilder var root: Root

    var body: some View {
        NavigationStack(path: Binding(get: { router.kidPaths[tab] ?? [] },
                                      set: { router.kidPaths[tab] = $0 })) {
            root
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: MPKidRoute.self) { route in
                    KidPageView(route: route)
                }
        }
    }
}

/// Çocuk alt sayfası (`MPKidRoute`): her sekmenin yığınında aynı.
struct KidPageView: View {
    let route: MPKidRoute

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var profileManager = ProfileManager.shared

    var body: some View {
        page
            .kidTabBarClearance()
            .toolbar(.hidden, for: .navigationBar)
    }

    @ViewBuilder
    private var page: some View {
        switch route {
        case .series(let child):
            SeriesView(childID: child)
        case .newWords(let id):
            if let profile = profile(id) {
                NewWordsView(profile: profile) { app.router.closeKidPage() }
            }
        case .familyCharacters(let id):
            if let profile = profile(id) { FamilyCharactersView(profile: profile) }
        case .bookCharacter(let id):
            // E4: kitap karakteri ayrı bir kimlik değil; kahraman düzenleyicisine gider.
            if let profile = profile(id) { HeroWardrobeView(profile: profile) }
        case .stickers(let id):
            if let profile = profile(id) { StickerAlbumView(profile: profile) }
        case .decor(let id):
            if let profile = profile(id) { DecorShopView(profile: profile) }
        case .wardrobe(let id):
            if let profile = profile(id) { HeroWardrobeView(profile: profile) }
        case .storyMap(let id):
            if let profile = profile(id) { StoryMapView(profile: profile) }
        case .badges(let id):
            if let profile = profile(id) { BadgesView(profile: profile) }
        case .journey(let id):
            if let profile = profile(id) { ReadingJourneyView(profile: profile) }
        }
    }

    private func profile(_ id: UUID) -> UserProfile? {
        profileManager.profiles.first { $0.id == id }
    }
}

/// Ebeveyn sekmesinin yığını: alt sayfalar (`MPParentRoute`) açık olan sekmeye
/// itilir; "Geri" `app.router.parentRoute`'u temizler.
private struct ParentTabStack<Root: View>: View {
    @ObservedObject var router: MPRouter
    let tab: MPParentTab
    @ViewBuilder var root: Root

    var body: some View {
        NavigationStack(path: Binding(
            get: { router.parentTab == tab ? router.parentPath : [] },
            set: { if router.parentTab == tab { router.parentPath = $0 } }
        )) {
            root
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: MPParentRoute.self) { route in
                    ParentRouteView(route: route)
                        .toolbar(.hidden, for: .navigationBar)
                }
        }
    }
}

private extension View {
    /// Kendi alt çubuğumuzun boşluğu yığının içine ulaşmaz (`GunlukLayout`);
    /// itilen sayfanın alt düğmesi çubuğun altında kalmasın.
    @ViewBuilder
    func kidTabBarClearance() -> some View {
        safeAreaPadding(.bottom, MPSize.kidTabBarHeight)
    }
}

/// İlk kurulum kapağının kimliği (09 + 10).
private struct FirstRunName: Identifiable {
    let name: String
    /// "Önce masal" (15 Aralık 2026): masal okunduktan ya da geçildikten sonra
    /// hesap oluşturma gelir.
    var beforeAccount = false
    var id: String { name }
}
