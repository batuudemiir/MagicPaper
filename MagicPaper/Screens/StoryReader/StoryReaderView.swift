import SwiftUI

/// Masal okuyucusu.
///
/// Kitabın kendisi. Etrafındaki ortam, sunum, durum ve erişilebilirlik burada;
/// sayfa çevirme hareketi `StoryReaderContainer` üzerinden UIKit'te (§4).
struct StoryReaderView: View {

    let story: Story
    /// Belirli bir sayfadan açmak için — kapaktan gelirken hep baştan.
    var startingPage: Int?

    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var settings: MPSettingsStore
    @Environment(\.locale) private var interfaceLocale
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.displayScale) private var displayScale
    @Environment(\.horizontalSizeClass) private var horizontalClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var verticalClass

    @StateObject private var model: StoryReaderModel
    /// Bu açılışın okuma kaydı (FAZ 14).
    @State private var recorder: ReadingSessionRecorder
    @StateObject private var favorites = MPFavorites.shared
    @StateObject private var streak = MPStreak.shared
    @ObservedObject private var profileManager = ProfileManager.shared
    @State private var readingChildID: UUID?
    @StateObject private var speech = MPSpeech.shared
    @StateObject private var words = ReaderWordSelection.shared

    /// Küçük Aa paneli açık mı; sayfa arkada canlı kalır.
    @State private var aaOpen = false
    /// Panelin ekrandaki üst kenarı; metni örterse sayfa kalkar.
    @State private var aaTop: CGFloat = 0
    /// Yeni kâğıdın dokunulan yerden yayılışı.
    @State private var spread: ReaderPaperChange?
    @State private var spreadCount = 0
    /// Anlatıcı sayfayı okuyor (kelime kartı ya da tek cümle değil).
    @State private var readsPage = false
    /// Okuma bitti, sayfa birazdan kendi çevrilecek.
    @State private var autoTurnTask: Task<Void, Never>?
    /// "?" balonunun yeri; soru kartı oradan büyür.
    @State private var askAnchor: UnitPoint = .bottom
    /// Ya okuma ya oyun sayar; duruyorsa okuyucu arka planda ya da gün bitti.
    @State private var clock = ReaderClock()
    /// Son yapraktaki oyun açık mı; bitince de okuyucu kapanana kadar açık sayılır.
    @State private var gameOpen = false
    @State private var gameFinished = false
    /// Günün süresinin dolduğu an; oyun sürüyorsa kapanış bekler (`LimitDuringGame`).
    @State private var limitReachedAt: Date?
    /// Bu oturumda ön planda geçen, diske yazılmış süre. Arka plana geçip
    /// dönmek oturumu bölmez — parçalar burada toplanır.
    @State private var sessionSeconds: Double = 0
    /// Bu oturumda tamamlanan yaprak geçişi sayısı.
    @State private var pagesTurned: Int = 0
    /// Gün bir kez işaretlenir; sonraki değerlendirmeler boşa çalışmasın.
    @State private var streakMarked = false
    /// Kontrolleri kendiliğinden gizleyen sayaç.
    @State private var autoHideTask: Task<Void, Never>?
    /// Günlük okuma bütçesini izleyen sayaç.
    @State private var budgetTask: Task<Void, Never>?
    /// Bugünün payı bitti — okuma burada durur.
    @State private var budgetSpent = false
    /// "15 dakika daha" kapının arkasında: kapı açık mı.
    @State private var asksMoreTime = false
    /// "Az kaldı" bir kez söylenir.
    @State private var warnedAboutBudget = false
    /// "Konuşalım" kartı açık mı (Faz 11).
    @State private var talkOpen = false
    /// Sayfa dizini → soru; masal açılırken bir kez (`StoryTalkPrompts`).
    @State private var talkPrompts: [Int: String] = [:]
    /// Bu açılışta ailenin kaydı en az bir sayfada çaldı ("Tanıdık ses" rozeti).
    @State private var heardFamilyVoice = false
    /// Kitap kapağından açılıyor: kapak sırtından döner, altından sayfa çıkar.
    @State private var cover = OpeningCover.waiting
    private let opensFromCover: Bool

    init(story: Story, startingPage: Int? = nil, opensFromCover: Bool = false) {
        self.opensFromCover = opensFromCover
        self.story = story
        self.startingPage = startingPage
        _model = StateObject(wrappedValue: StoryReaderModel(
            story: ReaderStory(from: story),
            startingAt: startingPage,
            savedPage: story.lastReadPage,
            resumePage: story.isFinished ? nil : story.resumePage
        ))
        _recorder = State(initialValue: ReadingSessionRecorder(story: story))
    }

    private var theme: MP.ReadTheme { settings.readingTheme(chosen: app.readTheme) }

    /// Kâğıt, sayfalar ve düğmeler. Gövde üç parçadır: derleyici tek ifadede çözemiyor.
    private var pages: some View {
        ZStack {
            // Kâğıt en altta ve kesintisiz: sayfa denetleyicisi geçiş sırasında
            // ne yaparsa yapsın arkasında hep kâğıt var.
            ReaderPaper(theme: theme)

            StoryReaderContainer(
                model: model,
                theme: theme,
                page: leaf(at:),
                onTurnCompleted: turnCompleted,
                onTap: toggleControls,
                reduceMotion: reduceMotion,
                onHold: MPFeatures.deviceNarration ? hold(at:) : nil
            )
            // `transitionStyle` yalnızca init'te verilebilir, sonradan
            // değiştirilemez. `.id` olmadan, okuyucu açıkken "Hareketi Azalt"ı
            // açan biri sayfa kıvrımıyla okumaya devam ederdi — ayarı tam da
            // o kıvrımı istemediği için açmış olmasına rağmen. Değer değişince
            // SwiftUI denetleyiciyi baştan kurar, koordinatör de bulunduğu
            // yaprakta yeniden bağlanır.
            .id(reduceMotion)
            .background {
                GeometryReader { geometry in
                    Color.clear.task(id: "\(model.leafIndex):\(scenePhase):\(geometry.size):\(typeSize):\(displayScale)") {
                        guard scenePhase == .active else { return }
                        // The visible leaf gets its first opportunity to request its artwork.
                        do { try await Task.sleep(for: .milliseconds(180)) } catch { return }
                        await prefetchAdjacentArt(size: geometry.size)
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .modifier(ReaderAaLift(room: model.room, page: aaOpen ? model.currentPage?.index : nil,
                                   panelTop: aaTop, safeTop: model.readerSafeTop))
            .ignoresSafeArea()

            if let spread, let page = model.currentPage {
                StoryPageView(page: page, model: model, app: app, settings: settings, theme: spread.from)
                    .modifier(ReaderPaperSpread(from: spread.origin, onDone: { self.spread = nil }))
                    .id(spread.id)
                    .modifier(ReaderAaLift(room: model.room, page: aaOpen ? model.currentPage?.index : nil,
                                   panelTop: aaTop, safeTop: model.readerSafeTop))
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            // Koşulsuz. Kapat düğmesinin kendisi hep burada, geri kalanı
            // `showsSecondary` ile geliyor gidiyor.
            chrome
            // Kontroller her zaman sayfanın üstünde dokunulur. Sıra tek başına
            // yetmiyordu: sol kenar şeridinde (genişliğin %15'i) sayfanın
            // dokunma işleyicisi Kapat'ı yutuyor ve sayfayı geri çeviriyordu;
            // okuyucudan çıkılamıyordu. Açık z sırası bunu kapatır.
            .zIndex(1)
        }
        .overlay {
            if showsOpeningCover {
                ReaderOpeningCover(art: LibraryShelfModel.coverArt(story), theme: theme,
                                   evening: isEvening, run: cover.rawValue)
            }
        }
        .background(theme.paper.ignoresSafeArea())
        // Üst güvenli alan yapraklara modelden ulaşır: sayfa denetleyicisi
        // yaprağa iletmezse metin kapat düğmesinin altına akıyordu.
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear { measure(proxy) }
                    .onChange(of: proxy.safeAreaInsets) { measure(proxy) }
                    .onChange(of: proxy.size) { measure(proxy) }
            }
            // Güvenli alanı yok saymaz: yok sayan ölçüm üst boşluğu sıfır okuyordu ve
            // metnin ilk satırı Kapat düğmesinin altına giriyordu (11 Aralık).
            .accessibilityHidden(true)
        }
        .animation(MP.M.gated(MP.M.easeOut), value: model.controlsVisible)
        // Aa panelinden seçilen kâğıt yayılır; öteki değişim (uyku saati) solarak gelir.
        .animation(spread == nil ? MP.M.gated(MP.M.base) : nil, value: theme)
        .animation(MP.M.gated(MP.M.base), value: aaOpen)
        // Çentiksiz telefonda durum çubuğu gizlenince güvenli alan daralır, okunan metin
        // yukarı sıçrardı (26 Aralık 2026); orada çubuk yerinde kalır.
        // Tam sayfa resimde saat hiç görünmez: gündüz siyah kalıyor, koyu gökte okunmuyordu.
        .statusBarHidden((!model.controlsVisible || model.currentPage?.composition == .picture)
                         && model.readerSafeTop > MP.S.x6)
    }

    /// Sayfaların üstüne gelen kartlar: kelime, "Konuşalım", okuma vakti, Aa.
    private var pagesWithCards: some View {
        pages
        // Bütçe biterse okuma yerinde durur: sayfa arkada kalır, üstüne sakin
        // bir kapanış gelir. Masalı yarıda kesmek hoş değil ama bir limitin
        // "masalın sonuna kadar" beklemesi limit olmaktan çıkar — bu yüzden
        // beş dakika önceden haber veriliyor.
        .overlay(alignment: .bottom) {
            if let word = words.selected {
                ZStack(alignment: .bottom) {
                    // Kartın dışına dokunmak kartı kapatır, sayfayı çevirmez.
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { words.selected = nil }
                        .accessibilityHidden(true)
                    ReaderWordCard(word: word, theme: theme,
                                   onSpeak: MPFeatures.deviceNarration
                                       ? { readsPage = false
                                           model.heldSentence = nil
                                           speech.speak("\(word.term). \(word.meaning)", language: story.language.narrationLanguage) } : nil,
                                   onClose: { words.selected = nil })
                        // "Meraklı parmak": rozet masal sonunda verilir.
                        .onAppear { markWordCardOpened() }
                        .padding(.horizontal, MPSpacing.screenH)
                        .padding(.bottom, hillInset)
                }
                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                .zIndex(2)
            }
        }
        .animation(MP.M.gated(MP.M.base), value: words.selected)
        // Faz 11: "Konuşalım". Balon arkadaşın yanında (`ReaderChrome`); kart ondan büyür.
        .overlay {
            if talkOpen, let question = talkQuestion, words.selected == nil {
                ZStack(alignment: .bottom) {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { closeTalk() }
                        .accessibilityHidden(true)
                    ReaderTalkCard(question: question, theme: theme, onClose: closeTalk)
                        .padding(.horizontal, MPSpacing.screenH)
                        .padding(.bottom, hillInset)
                }
                .transition(reduceMotion ? .opacity
                            : .scale(scale: 0.08, anchor: askAnchor).combined(with: .opacity))
            }
        }
        .animation(MP.M.gated(MP.M.spring), value: talkOpen)
        // Okuma vakti dolunca arkadaki sayfa ve düğmeler VoiceOver'a da kapalı.
        .accessibilityHidden(budgetSpent)
        .overlay {
            if budgetSpent {
                ReaderTimeUpLeaf(theme: theme, cast: EndingCast(story: story),
                                 page: model.currentPage.map {
                                     StoryPageView(page: $0, model: model, app: app, settings: settings, theme: theme)
                                 },
                                 readerSafeTop: model.readerSafeTop, onMoreTime: { asksMoreTime = true },
                                 onClose: close)
                    .transition(.opacity)
            }
        }
        .fullScreenCover(isPresented: $asksMoreTime) {
            ParentalGateView(onSuccess: giveMoreTime, onCancel: { asksMoreTime = false })
        }
        .overlay(alignment: .bottom) {
            if aaOpen {
                ZStack(alignment: .bottom) {
                    // Panelin dışına dokunmak kapatır, sayfayı çevirmez.
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture(perform: closeSettings)
                        .accessibilityHidden(true)
                    ReaderAaPanel(theme: theme, listens: canSpeakPage, onPaper: choosePaper, onClose: closeSettings)
                        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { aaTop = $0 }
                        .padding(.top, MP.S.x10)
                }
                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    var body: some View {
        pagesWithCards
        // VoiceOver kaydırma jestini tüketir; sayfa çevirme yine de çalışmalı.
        .accessibilityScrollAction { edge in
            switch edge {
            case .leading:  model.turn(by: -1)
            case .trailing: model.turn(by: 1)
            default: break
            }
        }
        .accessibilityAction(named: "Sonraki sayfa") { model.turn(by: 1) }
        .accessibilityAction(named: "Önceki sayfa") { model.turn(by: -1) }
        // Hareketi Azalt değişince yapraklar yeniden kurulur, açık oyun da kapanır.
        .onChange(of: reduceMotion) { _, _ in if gameOpen { gameChanged(.left) } }
        .onAppear(perform: open)
        .onDisappear(perform: closeDown)
        // Masal yatayda da okunur; uygulamanın geri kalanı dikey.
        .mpAllowsLandscape()
        .onChange(of: scenePhase) { _, phase in
            // Sayfa çevrilirken arka plana geçilebilir (§25).
            if phase != .active {
                model.persistProgress()
                // Ve okuma sayacı orada durur.
                //
                // Süre bugüne kadar "okuyucu açıldı → kapandı" arası duvar
                // saatiydi: masalı açık bırakıp telefonu cebe koyan biri bir
                // saat "okumuş" sayılıyordu. Ebeveyn panelindeki rakam yanlış
                // oluyordu ama kimseye bir şey yapmıyordu — günlük limit bu
                // sayının üstüne kurulduğu anda, yanlış rakam çocuğun bugünkü
                // okumasını yiyen bir şeye dönüşüyor.
                cancelAutoTurn()
                pauseReading()
            } else {
                resumeReading()
            }
        }
        .onChange(of: profileManager.currentProfile?.id) { _, id in
            guard id != readingChildID else { return }
            closeDown()
            dismiss()
        }
        .onChange(of: speech.voiceUnavailable) { _, unavailable in
            if unavailable {
                app.showToast("Bu masalın dilinde ses bulunamadı. Okumaya devam edebilirsin.",
                              symbol: "speaker.slash")
            }
        }
        .onChange(of: isNight) { _, night in model.night = night }
        .onChange(of: words.selected) { _, word in if word != nil { cancelAutoTurn() } }
        .onChange(of: model.leafIndex) { _, _ in
            model.persistProgress()
            pageChanged()
        }
    }

    private func prefetchAdjacentArt(size: CGSize) async {
        let isSpread = horizontalClass == .regular && size.width > size.height * 1.15
            && !typeSize.isAccessibilitySize
        let index = model.leafIndex
        // Tam sayfa resim hızlı çevirmede de hazır olsun: bir sonrakinin sonrası da yüklenir.
        let further = model.currentPage?.composition == .picture ? [index + 2] : []
        for neighbor in [index + 1, index - 1] + further {
            guard !Task.isCancelled else { return }
            guard model.story.leaves.indices.contains(neighbor),
                  case let .page(page) = model.story.leaves[neighbor],
                  page.scene == nil else { continue }
            if page.composition == .spot {
                let spotWidth = min(size.width - StoryPageView.gutter * 2, MP.S.x10 * 5) * displayScale
                if let art = page.art, art.isBundledSpot {
                    _ = await ReaderImageLoader.shared.image(art: art, targetPixelWidth: spotWidth)
                } else if let file = page.imageRef {
                    _ = await ReaderImageLoader.shared.image(named: file, targetPixelWidth: spotWidth)
                }
            } else if let file = page.imageRef {
                let width = (isSpread ? size.width / 2 : size.width) * displayScale
                _ = await ReaderImageLoader.shared.image(
                    named: file, targetPixelWidth: page.composition == .picture ? ReaderImageLoader.picturePixels : width)
            }
        }
    }

    // MARK: - Yapraklar

    /// Yaprak, durumu kendisi dinler — değer olarak verilmez.
    /// Gerekçe `StoryLeafView`'ın başında.
    private func leaf(at index: Int) -> some View {
        StoryLeafView(
            index: index,
            story: story,
            model: model,
            onClose: close,
            onGoodNight: {
                app.sayGoodNight(after: story)
                close()
            },
            onGame: gameChanged
        )
        .environmentObject(app)
        // UIKit page hosts receive the reader's current accessibility environment.
        .environment(\.dynamicTypeSize, typeSize)
        .environment(\.verticalSizeClass, verticalClass)
    }

    // MARK: - Yaşam döngüsü

    private func open() {
        // Anlatıcının modeli arka planda yüklensin; "Sesli oku"da ilk sayfa beklemesin.
        if MPFeatures.deviceNarration { EMANarrator.prewarm() }
        // Burada seri İŞARETLENMEZ. Açmak okumak değildir; günü işaretleyen
        // olay anlamlı bir okuma oturumudur (`MPReadingSession`), ve o karar
        // ilk sayfa çevriminde ya da oturum kapanırken verilir.
        //
        // "En son hangi masal" sorusunun cevabı ise burada yazılır: kütüphane
        // için açmak gerçekten bir olaydır — kaldığı yerden devam edebilmek
        // için masalın açıldığını bilmek gerekir (`markOpened`'ın gerekçesi).
        // İki defter, iki farklı soru.
        model.night = isNight
        readingChildID = story.childProfileID ?? profileManager.currentProfile?.id
        StoryGenerationManager.shared.markOpened(storyId: story.id)
        if scenePhase == .active { clock.start(.reading, at: Date()) }
        talkPrompts = StoryTalkPrompts.pagePrompts(for: story)
        MPHaptics.prepare()
        openCover()
        // "Dinle" ile açılan masal kapakta beklemesin: ilk sayfaya geçip
        // okumaya başlar. Eskiden kapakta sessiz kalıyordu, düğme hiçbir şey
        // yapmıyor sanılıyordu (9 Aralık incelemesi).
        if app.readerListens, model.currentPage == nil, !model.isOnEndingLeaf,
           let first = model.story.leaves.firstIndex(where: { $0.page != nil }) {
            model.go(toLeaf: first)
        }
        if app.readerShouldSpeak(settings: settings), let text = model.currentPage?.spokenText {
            speakPage(text)
        }
        // Ailenin sesi başka cihazda kaydedildiyse sayfalar şimdi iner (FAZ 18).
        Task { await VoiceRecordingStore.shared.prefetch(story.id) }
        model.dayGame = StoryGame.pick(blueprintID: story.origin?.blueprintID, family: nil, night: false)
        Task {
            await SeriesManager.shared.prepareEnding(for: story)
            // Genel motorun masalında oyunu aile seçer; katalog arka planda okunur.
            if let origin = story.origin {
                let family = await OfflineStoryService.shared.storyFamily(for: origin)
                model.dayGame = StoryGame.pick(blueprintID: origin.blueprintID, family: family, night: false)
            }
        }
        scheduleAutoHide()
        startBudgetWatch()
    }

    // MARK: - Açılan kapak

    private var isEvening: Bool { MPBedtime.isBedtime(settings: settings) || theme.isDark }

    /// Kapak yaprağından başlayan masalda kapak zaten sayfanın kendisi.
    private var showsOpeningCover: Bool {
        cover.shows(wanted: opensFromCover && !reduceMotion, onCoverLeaf: isOnCoverLeaf)
    }

    private var isOnCoverLeaf: Bool {
        if case .cover = model.currentLeaf { return true }
        return false
    }

    private func openCover() {
        guard cover == .waiting else { return }
        cover = cover.opened(wanted: opensFromCover && !reduceMotion, onCoverLeaf: isOnCoverLeaf)
        guard cover == .running else { return }
        Task { @MainActor in
            let total = CoverOpenMotion.seconds(evening: isEvening)
            try? await Task.sleep(for: .seconds(total * MP.M.CoverOpenBeat.hold))
            // Akşam yalnızca hafif bir dokunuş; kâğıt sesi gündüz.
            if isEvening { MPHaptics.tap() } else { MPHaptics.pageTurn() }
            try? await Task.sleep(for: .seconds(total * (1 - MP.M.CoverOpenBeat.hold)))
            cover = .done
        }
    }

    private func closeDown() {
        autoHideTask?.cancel()
        budgetTask?.cancel()
        cancelAutoTurn()
        model.persistProgress()
        commitReadingTime()
        recordSession()
        speech.stop()
        // Uyku modu aynı yeri kullanır; okuyucudan sonra bize ait bir iş kalmasın.
        speech.onFinished = nil
    }

    /// Oyun sürerken Kapat önce oyunu kapatır; ikinci dokunuş okuyucuyu.
    private func closeButton() {
        if gameOpen, !gameFinished, !budgetSpent { model.gameClosings += 1 } else { close() }
    }

    private func close() {
        model.persistProgress()
        dismiss()
    }

    /// Arka plana geçerken: o ana kadarki süre yazılır, sayaçlar durur.
    private func pauseReading() {
        budgetTask?.cancel()
        commitReadingTime()
    }

    /// Öne dönerken: sayaç yeniden başlar, bütçe bugünün güncel toplamıyla
    /// yeniden hesaplanır (arada gün değişmiş bile olabilir).
    private func resumeReading() {
        guard !budgetSpent, clock.activity == nil, readingChildID == profileManager.currentProfile?.id else { return }
        clock.start(gameOpen ? .playing : .reading, at: Date())
        startBudgetWatch()
    }

    private func commitReadingTime() {
        guard let done = clock.stop(at: Date()) else { return }
        if done.activity == .reading { sessionSeconds += done.seconds }
        if let readingChildID, !profileManager.profiles.contains(where: { $0.id == readingChildID }) { return }
        // Oyun günlük sınırdan düşer, okuma defterine yazılmaz.
        guard done.activity == .reading else { return MPPlayTime.add(done.seconds, for: readingChildID) }
        let ledger = readingChildID == streak.profileID ? streak : MPStreak(profileID: readingChildID)
        ledger.addReadingTime(done.seconds)
        markStreakIfEarned(in: ledger)
    }

    // MARK: - Okuma oturumu

    /// Şu ana kadarki oturum. Ön planda geçen ve henüz yazılmamış süre de
    /// sayılır — yoksa bir sayfa çevrilmeden okunan masal yalnızca kapanışta
    /// değerlendirilirdi.
    private var readingSession: MPReadingSession {
        MPReadingSession(secondsRead: sessionSeconds + clock.unsavedReading(at: Date()),
                         pagesTurned: pagesTurned)
    }

    /// Günü işaretlemenin tek yeri. Kural `MPReadingSession`'da; burada
    /// yalnızca "bir kez" garantisi var.
    private func markStreakIfEarned(in ledger: MPStreak? = nil) {
        guard !streakMarked else { return }
        if (ledger ?? streak).markReadingSession(readingSession) {
            streakMarked = true
            // Faz 14: okunan akşam hatırlatma gitmez.
            if settings.reminder { MPReminder.readTonight() }
        }
    }

    // MARK: - Günlük okuma bütçesi

    /// Ebeveynin koyduğu limitin okuyucudaki karşılığı.
    ///
    /// `secondsBeforeSession` okuyucu açılırken dondurulur: bu oturumun süresi
    /// henüz diske yazılmadığı için, geçen süre ayrıca elde sayılır. İkisini
    /// birden `streak`ten okumak, bu oturumu iki kez saymak olurdu.
    private func budget(startedAt: Double) -> MPReadingBudget {
        MPReadingBudget(
            isEnabled: settings.screenLimit,
            dailyLimitMinutes: settings.limitMinutes(for: streak.profileID)
                + MPExtraTime.minutes(for: streak.profileID),
            secondsBeforeSession: startedAt
        )
    }

    /// Beş dakikalık uyarı — bir çocuğa "bitti" demeden önce "az kaldı" demek.
    private static let budgetWarningSeconds: Double = 5 * 60
    private static let budgetTickNanoseconds: UInt64 = 20_000_000_000

    private func startBudgetWatch() {
        guard settings.screenLimit else { return }
        let before = secondsSpentToday
        let opened = Date()
        let plan = budget(startedAt: before)

        // Gün zaten dolmuşsa masal hiç açılmaz: kapanış yaprağı en baştan.
        if plan.isExhausted(sessionSeconds: 0) {
            if limitReached() { return }
        } else {
            limitReachedAt = nil
        }

        budgetTask?.cancel()
        budgetTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: StoryReaderView.budgetTickNanoseconds)
                guard !Task.isCancelled else { return }
                let elapsed = Date().timeIntervalSince(opened)
                guard let remaining = plan.remainingSeconds(sessionSeconds: elapsed) else { return }

                if remaining <= 0 {
                    if limitReached() { return }
                    continue
                }
                if remaining <= StoryReaderView.budgetWarningSeconds, !warnedAboutBudget, !gameOpen {
                    warnedAboutBudget = true
                    app.showToast("Bugünkü masal vaktinden 5 dakika kaldı", symbol: "hourglass")
                }
            }
        }
    }

    /// Bugün sınırdan düşen süre: okuma ve masal oyunu.
    private var secondsSpentToday: Double {
        streak.secondsToday + MPPlayTime.seconds(for: streak.profileID)
    }

    /// Süre doldu. Oyun oynanıyorsa kısa bir süre beklenir; `true` dönerse izlemek biter.
    private func limitReached() -> Bool {
        let since = limitReachedAt ?? Date()
        limitReachedAt = since
        switch LimitDuringGame.answer(playing: gameOpen, finished: gameFinished, overBy: Date().timeIntervalSince(since)) {
        case .wait: return false
        case .letFinish: return true
        case .endNow:
            endForToday()
            return true
        }
    }

    /// Son yapraktaki oyunun haberi: süre okumadan oyuna, oyundan okumaya geçer.
    private func gameChanged(_ event: GameEvent) {
        switch event {
        case .started:
            guard !gameOpen, !budgetSpent else { return }
            commitReadingTime()
            gameOpen = true
            clock.start(.playing, at: Date())
        case .finished:
            gameFinished = true
        case .left:
            guard gameOpen, !budgetSpent else { return }
            commitReadingTime()
            gameOpen = false
            gameFinished = false
            if limitReachedAt != nil { return endForToday() }
            clock.start(.reading, at: Date())
        }
    }

    /// Bugünlük bitiş.
    ///
    /// Süre burada hemen diske yazılıyor: kapanış yaprağına bakarak geçen
    /// dakikalar okuma değildir, ve yazmadan beklemek yarınki bütçeden çalardı.
    private func endForToday() {
        budgetTask?.cancel()
        cancelAutoTurn()
        aaOpen = false
        talkOpen = false
        speech.stop()
        model.persistProgress()
        commitReadingTime()
        // Süre bittiyse oturum da bitti; okuyucu kapanınca ikinci kez yazılmaz.
        // Masalı çocuk bırakmadı, gün bitti: yarıda bırakma sayılmaz.
        recordSession(interrupted: true)
        gameOpen = false
        gameFinished = false
        model.dayEnded = true
        withAnimation(MP.M.gated(MP.M.easeOut)) { budgetSpent = true }
    }

    /// Kapıyı ebeveyn açtı: masal kaldığı sayfadan 15 dakika daha sürer. Önceki
    /// oturum kapandı; devamı yeni bir oturumdur.
    private func giveMoreTime() {
        MPExtraTime.add(for: streak.profileID, limitMinutes: settings.limitMinutes(for: streak.profileID),
                        secondsToday: secondsSpentToday)
        asksMoreTime = false
        warnedAboutBudget = false
        limitReachedAt = nil
        model.dayEnded = false
        recorder = ReadingSessionRecorder(story: story)
        withAnimation(MP.M.gated(MP.M.easeOut)) { budgetSpent = false }
        // Kapı kapanırken okuyucu "öne döndü" haberi almaz; sayaç burada başlar.
        resumeReading()
    }

    /// Oturumun kaydı: çocuğun kendi okuma kaydı ve, ebeveyn izin verdiyse,
    /// anonim bir okuma olayı (FAZ 14).
    private func recordSession(interrupted: Bool = false) {
        recorder.close(furthestPage: model.furthestPageReached, session: readingSession,
                       interrupted: interrupted)
    }

    // MARK: - Sayfa çevirme

    /// Yalnızca tamamlanmış bir çevirmede. Sürüklerken değil. Uyku masalında kâğıt sesi yok.
    private func turnCompleted() {
        if model.night { MPHaptics.tap() } else { MPHaptics.pageTurn() }
    }

    private func pageChanged() {
        model.persistProgress()
        words.selected = nil
        talkOpen = false
        aaOpen = false
        spread = nil
        // Kendi çevrilen sayfa okunmaya devam eder; beklerken elle çevrilen de.
        let listening = autoTurnTask != nil
        cancelAutoTurn()

        // Bir yaprağın çevrilmesi, o masalın okunduğunun kitaba ait kanıtıdır.
        // Süre eşiğini beklemeden günü işaretler: çocuk okurken serinin
        // yanmasını okuyucunun kapanmasına bağlamak, olayı yine yanlış ana
        // taşımak olurdu.
        pagesTurned += 1
        markStreakIfEarned()
        // Sayfa oyunun altından çevrildi (VoiceOver): son yaprak haber veremeden gider.
        if gameOpen, !model.isOnEndingLeaf { gameChanged(.left) }

        if model.isOnEndingLeaf {
            speech.stop()
            // Düzen 10: ilk kez biten masalın çıkartması; Odam'da bir kez nokta.
            if !story.isFinished { MPStickerNews.shared.mark(story.childProfileID) }
            recorder.reachedEnding()
            MPFunnel().storyFinished()
            // Rozetler (FAZ 17): yalnızca okuyarak, aynı masal bir kez.
            if let profile = ProfileManager.shared.currentProfile, story.belongs(to: profile) {
                let awards = MPBadgeStore().recordFinished(story, profile: profile,
                                                           stories: StoryGenerationManager.shared.stories,
                                                           heardFamilyVoice: heardFamilyVoice)
                MPBadgeNews.shared.announce(awards, for: profile.id)
            }
            // The last page was reached: for a series episode, that is what
            // the next episode waits on (FAZ 13).
            SeriesManager.shared.markRead(story)
            // Faz 11: akşam biten masal, akşam sırasının masal adımıdır.
            if MPBedtime.isBedtime(settings: settings) {
                MPBedtimeRoutine.shared.mark(.story, for: ProfileManager.shared.currentProfile?.id)
            }
            return
        }

        // Sesli okuma açıksa yeni sayfa kendiliğinden okunur.
        let wasReading = readsPage && speech.isSpeaking && !speech.isPaused
        if let text = model.currentPage?.spokenText, wasReading || listening || app.readerShouldSpeak(settings: settings) {
            speakPage(text)
        } else {
            readsPage = false
            speech.stop()
        }

        if let folio = model.folio {
            UIAccessibility.post(notification: .pageScrolled, argument: folio)
        }
    }

    // MARK: - Kontroller

    private func toggleControls() {
        withAnimation(MP.M.gated(MP.M.easeOut)) { model.toggleControls() }
        if model.controlsVisible { scheduleAutoHide() } else { autoHideTask?.cancel() }
    }

    /// Kontroller okuma başlayınca kendiliğinden çekilir.
    ///
    /// 4,5 saniye. Önce 3 denendi ve telefonu tutan bir ebeveyn için fazla
    /// hızlıydı: kapatmak isteyen kişi düğmeyi kaybediyor, geri getirmek için
    /// önce bir kez dokunmak zorunda kalıyordu.
    private static let autoHideDelay: UInt64 = 4_500_000_000

    private func scheduleAutoHide() {
        autoHideTask?.cancel()
        #if DEBUG
        if MPDebugLaunch.readerStays { return }
        #endif
        autoHideTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: StoryReaderView.autoHideDelay)
            guard !Task.isCancelled, !aaOpen, !talkOpen else { return }
            withAnimation(MP.M.gated(MP.M.easeOut)) { model.hideControls() }
        }
    }

    // MARK: - Aa paneli

    private func openSettings() {
        autoHideTask?.cancel()
        talkOpen = false
        aaOpen = true
    }

    private func closeSettings() {
        aaOpen = false
        scheduleAutoHide()
    }

    /// Yeni kâğıt dokunulan yerden yayılır. Uyku saatinde gösterilen kâğıt
    /// değişmez; seçim yine saklanır.
    private func choosePaper(_ paper: MP.ReadTheme, at point: CGPoint) {
        guard paper != app.readTheme else { return }
        let old = theme
        MPHaptics.selection()
        if settings.readingTheme(chosen: paper) != old, !reduceMotion, model.currentPage != nil {
            spreadCount += 1
            spread = ReaderPaperChange(id: spreadCount, from: old, origin: point)
        }
        app.readTheme = paper
    }

    private func measure(_ proxy: GeometryProxy) {
        model.readerSafeTop = proxy.safeAreaInsets.top
        model.readerSafeHeight = proxy.size.height
        model.readerSafeBottom = proxy.safeAreaInsets.bottom
        model.readerSides = ReaderSides(leading: proxy.safeAreaInsets.leading, trailing: proxy.safeAreaInsets.trailing,
                                        width: proxy.size.width)
    }

    private func toggleFavorite() {
        let now = favorites.toggle(story.id)
        MPHaptics.tap()
        app.showToast(now ? "Favorilere eklendi" : "Favorilerden çıkarıldı",
                      symbol: "heart.fill")
        scheduleAutoHide()
    }

    private var isOnEnding: Bool {
        if case .ending = model.currentLeaf { return true }
        return false
    }

    /// Bu sayfanın ailenin sesiyle kaydı, "Kim okusun?" ailenin sesiyse.
    private var familyRecording: URL? {
        model.currentPage.flatMap { MPNarration.recording(story.id, page: $0.index) }
    }

    /// Sayfayı sesli okur; kayıt ailenin sesiyse rozet için not edilir.
    /// Ailenin sesi yoksa masalın stüdyo seslendirmesi, o da yoksa cihazın anlatıcısı.
    private func speakPage(_ text: String) {
        let family = familyRecording
        let recorded = recordedAudio
        // Cihaz anlatıcısı kapalıyken (`MPFeatures.deviceNarration`) kayıtsız sayfa sessiz kalır.
        guard recorded != nil || MPFeatures.deviceNarration else { return }
        model.heldSentence = nil
        readsPage = true
        speech.onFinished = speechFinished
        speech.speak(text, language: story.language.narrationLanguage, recording: recorded)
        if family != nil { heardFamilyVoice = true }
    }

    /// Bu sayfanın kayıtlı sesi: ailenin sesi, yoksa stüdyo seslendirmesi.
    private var recordedAudio: URL? {
        familyRecording ?? model.currentPage.flatMap { MPNarration.audio(story.id, page: $0.index) }
    }

    /// Sesli oku düğmesi: kayıtlı ses varsa ya da cihaz anlatıcısı açıksa.
    private var canSpeakPage: Bool {
        MPFeatures.deviceNarration || recordedAudio != nil || speech.isSpeaking
    }

    private func markWordCardOpened() {
        guard let profile = ProfileManager.shared.currentProfile, story.belongs(to: profile) else { return }
        MPBadgeStore().markWordCardOpened(for: profile, stories: StoryGenerationManager.shared.stories)
    }

    // MARK: - Konuşalım (Faz 11)

    private var talkQuestion: String? {
        guard settings.talkPrompts, let index = model.currentPage?.index else { return nil }
        return talkPrompts[index]
    }

    /// Kartlar tepenin üstünde durur; tepe çekildiyse sayfanın altında.
    private var hillInset: CGFloat {
        model.controlsVisible || keepsNext
            ? ReaderPageLayout.bottomChromeClearance(compactHeight: verticalClass == .compact) : MPSpacing.xxl
    }

    private func openTalk(from anchor: UnitPoint) {
        MPHaptics.tap()
        cancelAutoTurn()
        if speech.isSpeaking && !speech.isPaused { speech.pause() }
        autoHideTask?.cancel()
        askAnchor = anchor
        talkOpen = true
    }

    private func closeTalk() {
        talkOpen = false
        scheduleAutoHide()
    }

    private func toggleSpeech() {
        scheduleAutoHide()
        // Sayfa kendi çevrilmek üzereyken dokunmak durdurur.
        if autoTurnTask != nil { return cancelAutoTurn() }
        // Tek cümle okunurken dokunmak yalnızca onu susturur.
        if model.heldSentence != nil {
            model.heldSentence = nil
            return speech.stop()
        }
        let recording = recordedAudio
        guard recording != nil || MPFeatures.deviceNarration || speech.isSpeaking else { return }
        if !speech.isSpeaking { readsPage = true }
        speech.onFinished = speechFinished
        speech.toggle(model.currentPage?.spokenText ?? "", language: story.language.narrationLanguage, recording: recording)
        if familyRecording != nil, speech.isSpeaking { heardFamilyVoice = true }
    }

    // MARK: - Cümleyi dinlemek ve kendi çevrilen sayfa

    private func hold(at point: CGPoint) {
        guard !aaOpen, !talkOpen, words.selected == nil, let page = model.currentPage,
              let sentence = model.room.sentence(at: point, page: page.index) else { return }
        MPHaptics.selection()
        cancelAutoTurn()
        speech.stop()
        readsPage = false
        model.heldSentence = sentence
        speech.onFinished = speechFinished
        speech.speak(sentence.text, language: story.language.narrationLanguage)
    }

    private func speechFinished() {
        if model.heldSentence != nil { model.heldSentence = nil }
        guard readsPage else { return }
        readsPage = false
        guard settings.autoTurn, !aaOpen, !talkOpen, words.selected == nil, !budgetSpent,
              let page = model.currentPage, page.index < model.story.pageCount - 1 else { return }
        let wait = model.night ? MP.M.ReaderBeat.nightAutoTurn : MP.M.ReaderBeat.autoTurn
        autoTurnTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled else { return }
            model.turn(by: 1)
        }
    }

    private func cancelAutoTurn() {
        autoTurnTask?.cancel()
        autoTurnTask = nil
    }

    // MARK: - Kontrol katmanı

    /// 3-6 yaş ve resimli kitap: İleri hiç çekilmez.
    private var keepsNext: Bool { model.story.textLayout == .breath || model.currentPage?.composition == .picture }

    /// Ekranı kaplayan resmin yazı rengi; düğmeler de ona uyar, tepe çizilmez.
    private var pictureInk: StoryPagePicture.Ink? {
        guard let page = model.currentPage, page.composition == .picture,
              ReaderPageLayout.pictureFills(width: model.readerSides.width, height: model.readerSafeHeight,
                                            accessibility: typeSize.isAccessibilitySize) else { return nil }
        return page.art?.picture?.ink
    }

    private var isNight: Bool { story.mpMode == .bedtime || MPBedtime.isBedtime(settings: settings) }

    /// Resminde masalın arkadaşı duran sayfalar: arkadaş oraya atlar, taşta kalmaz.
    private var friendPages: Set<Int> {
        guard let companion = story.origin?.companionID, WorldFriend(companionID: companion) != nil else { return [] }
        return Set(model.story.leaves.compactMap(\.page)
            .filter { $0.composition == .spot && $0.art?.isBundledSpot == true && $0.art?.subjectID == companion }
            .map(\.index))
    }

    private var isReadingAloud: Bool { (speech.isSpeaking && !speech.isPaused) || autoTurnTask != nil }

    private var chrome: some View {
        ReaderChrome(
            theme: pictureInk?.paper ?? theme,
            isFavorite: favorites.contains(story.id),
            isSpeaking: isReadingAloud,
            canSpeak: canSpeakPage,
            familyVoice: familyRecording != nil,
            // Masal sonu tam ekran bir an: yalnızca kapat kalır.
            showsSecondary: model.controlsVisible && !isOnEnding,
            showsFavorite: isOnCoverLeaf,
            pageLabel: model.folio.map { MPAppLanguage.interfaceFormat("Sayfa %@", locale: interfaceLocale, $0) },
            canGoNext: model.canGoNext,
            isLastPage: model.shownPage == model.story.pageCount - 1,
            keepsNext: keepsNext,
            night: model.night,
            companionID: story.origin?.companionID,
            friendPages: friendPages,
            flagPage: model.flag.page,
            asks: talkQuestion != nil && model.headingLeaf == nil && !talkOpen && !aaOpen && words.selected == nil,
            room: model.room,
            overPicture: pictureInk != nil,
            closeLabel: gameOpen && !gameFinished ? "Oyunu kapat" : "Kapat",
            onClose: closeButton,
            onToggleFavorite: toggleFavorite,
            onToggleSpeech: toggleSpeech,
            onOpenSettings: openSettings,
            onNext: { model.turn(by: 1); scheduleAutoHide() },
            onAsk: openTalk(from:),
            pagePreviews: model.story.pagePreviews,
            pageIndex: model.shownPage,
            thumbnail: previewPage,
            onSeek: { page in
                model.jump(toPage: page)
                scheduleAutoHide()
            },
            onTouch: {
                if model.controlsVisible { scheduleAutoHide() } else { toggleControls() }
            },
            onScrubbing: { active in
                if active {
                    cancelAutoTurn()
                    autoHideTask?.cancel()
                } else {
                    scheduleAutoHide()
                }
            }
        )
    }

    /// Sürüklerken önizlemede resmi görünecek sayfa.
    private func previewPage(_ index: Int) -> ReaderPage? {
        let leaf = model.story.leafIndex(forPage: index)
        guard model.story.leaves.indices.contains(leaf), let page = model.story.leaves[leaf].page,
              page.scene == nil, page.imageRef != nil || page.art?.isBundledSpot == true else { return nil }
        return page
    }
}
