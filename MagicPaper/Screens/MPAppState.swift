import Combine
import SwiftUI

// MARK: - Uygulama durumu

/// Oturumluk uygulama durumu: okuyucu, masal yazma, akşam akışı, bildirim.
/// Kalıcı veri mevcut servislerde kalır. Gezinme `router`'da (`docs/ARCHITECTURE.md`).
@MainActor
final class MPAppState: ObservableObject {

    /// Sekme, yığın, sheet ve ebeveyn odası. Görünümler `app.router` ile okur;
    /// değişiklikleri buradan da yayınlanır, böylece mevcut gözlemciler güncellenir.
    var router = MPRouter()
    private var routerChanges: AnyCancellable?

    init() {
        routerChanges = router.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
    }

    // Tam ekran yollar
    /// The new two-choice creation flow.
    @Published var showStoryCreation = false
    /// A mode chosen on the home screen; the flow then opens at "Masalda
    /// kimler olsun?". Nil opens it at the modes. Cleared when the flow closes.
    @Published var creationPreset: StoryMode?
    /// 14 · "Bu karakterle masal yaz": a Masal ailem character already chosen.
    @Published var creationFamilyID: UUID?
    /// Ana sayfadaki günün konuğu: akış "Kim gelsin?"i sormadan türden başlar.
    @Published var creationFriendID: String?

    @Published var showPaywall = false
    /// "Profilini düzenle" sayfası açık olan çocuk (`ProfileAvatarPage`).
    @Published var avatarPickerProfileID: UUID?
    /// Seçilen resim şövaleden Profil'deki yerine uçuyor; konunca kart onu gösterir.
    @Published var avatarInFlight = false
    @Published var readerStory: Story?
    /// Masal sonundan ana sayfaya dönen kitabın uçuşu; bitince `nil`.
    @Published var endingFlight: EndingFlight?
    /// Okuyucu kitaplıktaki bu kapaktan açıldı: kapaktan büyüyerek gelir
    /// (Faz 13). Başka yerden açılınca nil, olağan geçiş.
    var readerZoomID: UUID?
    /// Akşam penceresinden açılan masal: yakınlaşma yok, yalnızca kapağı açılır.
    var readerCoverID: UUID?
    /// Son kapanan okuyucunun masalı: yarım kaldıysa ayracı kapağına iner.
    @Published var bookmark: Bookmark?
    struct Bookmark: Equatable {
        let storyID: UUID
        let id = UUID()
    }
    /// Masal yazma ekranı bu mod karosundan açıldı: karodan büyüyerek gelir.
    var creationZoomID: String?
    /// Okuyucu hangi sayfadan açılsın; `nil` kaldığı yerden.
    @Published var readerStartPage: Int?
    /// 17 · Masal aksiyonları: kitaplıkta kapağa dokununca açılan sayfa.
    @Published var actionsStory: Story?
    /// Sayfa kapanınca açılacak masal (sayfa ile okuyucu aynı anda açılamaz).
    var pendingRead: (story: Story, startPage: Int?)?
    /// Okuyucu kapanınca yapılacak iş (masal sonu: "Bir masal daha", "İyi geceler").
    enum AfterReader { case create, sleep(Story) }
    var afterReader: AfterReader?
    /// "Önce masal": ilk masalın okuyucusu kapanınca, sonuna kadar okunmasa da
    /// hesap oluşturma gelir (15 Aralık 2026).
    var signInAfterReader = false
    /// Okuyucu onboarding'in içinde açık (ilk masal, hesaptan önce): masal sonu
    /// ana sayfaya değil, hesap oluşturmaya götürür (16 Aralık 2026, Batuhan).
    var readerInOnboarding = false
    /// 26 · Uyku modu (v2, `MPFeatures.sleepMode`).
    @Published var sleepSession: MPSleepSession?
    /// Uyku saatinde akşam kartının açtığı "Uyku masalı yaz" penceresi.
    /// Yalnızca karta dokununca açılır, kendiliğinden gelmez (15 Ekim 2026).
    @Published var showBedtimeSheet = false
    /// Pencerede seçilen yol: pencere kapandıktan sonra açılır (bir sayfa
    /// açıkken tam ekran sunum açılamaz).
    var pendingBedtimeChoice: BedtimeChoice?

    /// Okuyucu kapandıktan sonra (iki tam ekran sunum üst üste açılamaz).
    func runAfterReader() {
        noteFirstFinishedStory()
        if signInAfterReader {
            signInAfterReader = false
            MPWelcome.markFirstStoryDone()
        }
        guard let next = afterReader else { return }
        afterReader = nil
        switch next {
        case .create: startStoryCreation()
        case .sleep(let story):
            MPBedtimeRoutine.shared.mark(.light, for: ProfileManager.shared.currentProfile?.id)
            sleepSession = MPSleepSession(story: story)
        }
    }

    /// İlk biten masaldan sonra (Faz 8): "önce masal" sırası girişe geçer ve
    /// hatırlatma bir kez, değeri görüldükten sonra sorulur. Okuyucudan sonra
    /// başka bir iş varsa ("Bir masal daha") soru bekler.
    private func noteFirstFinishedStory() {
        let profile = ProfileManager.shared.currentProfile
        guard StoryGenerationManager.shared.stories.contains(where: { $0.isFinished && $0.belongs(to: profile) })
        else { return }
        MPWelcome.markFirstStoryDone()
        let settings = MPSettingsStore.shared
        // "Önce masal": giriş yoksa kapı şimdi girişe döner, bu sheet'i
        // taşıyan ContentView kapanır. Soru harcanmaz; girişten sonra biten
        // ilk masalda sorulur.
        let account = AccountService.shared
        let staysInApp = account.account != nil || account.deferredSignIn
        // "Bir masal daha" de giriş ekranında kesilmez: istek saklanır, giriş ve
        // onaydan sonra ikinci masal kendiliğinden açılır (ContentView).
        if !staysInApp, case .create = afterReader {
            afterReader = nil
            UserDefaults.standard.set(true, forKey: MPWelcome.continueAfterSignInKey)
        }
        if staysInApp && !settings.reminderAsked && afterReader == nil {
            settings.reminderAsked = true
            router.sheet = .reminder
        }
    }

    /// "Uyku masalı yaz" penceresi kapandıktan sonra seçilen yol.
    func runBedtimeChoice() {
        guard let choice = pendingBedtimeChoice else { return }
        pendingBedtimeChoice = nil
        switch choice {
        case .bedtimeStory: startStoryCreation(mode: .bedtime)
        case .resume(let story):
            readerCoverID = story.id
            read(story)
        case .otherStory: startStoryCreation()
        case .sleepMode: openSleepMode()
        }
    }

    /// Masal sonu "İyi geceler": uyku modu açıksa masal orada sürer; kapalıyken
    /// okuyucu kapanır ve Ana sayfa iyi geceler der.
    func sayGoodNight(after story: Story) {
        // Faz 11: "İyi geceler" akşam sırasının ışık adımıdır.
        MPBedtimeRoutine.shared.mark(.light, for: ProfileManager.shared.currentProfile?.id)
        if MPFeatures.sleepMode {
            afterReader = .sleep(story)
        } else {
            showToast("İyi geceler", symbol: "moon")
        }
    }

    /// "Bu akşamın masalı" (`MPTonight`): Ana sayfa kartının düğmesi, widget
    /// ve Siri (FAZ 19). Dışarıdan gelindiğinde (widget, Siri) "bugün
    /// okudun" durumu yeni masal akışını açmaz, Ana sayfada kalır.
    func openTonight(fromSurface: Bool = false, now: Date = Date(),
                     matching link: MPSurfaceLink? = nil) {
        if let link {
            openSurfaceBook(link)
            return
        }
        let resolved = MPTonightSource.current()
        switch resolved.tonight(at: now) {
        case .bedtime:
            // Faz 11: akşam kartı hep pencereyi açar; uyku modu oradaki
            // seçeneklerden biri ("Uyku modunda dinle"). Widget ve Siri'nin
            // uyku bağlantısı doğrudan `openSleepMode()`'a gider.
            showBedtimeSheet = true
        case .resume(let book):
            switch book.source {
            case .catalog:
                if let tale = ClassicsLibrary.shared.tale(book.storyID) { readClassic(tale) }
            case .original:
                if let daily = DailyStoryManager.shared.dailyStories.first(where: { $0.id == book.storyID }) {
                    readOriginal(daily)
                }
            case nil:
                if let story = resolved.resumeStory {
                    read(story)
                    if story.lastReadPage == nil { readerStartPage = 0 }
                }
            }
        case .unread(let recommendation), .reread(let recommendation):
            guard let id = recommendation.storyID else {
                if let daily = resolved.daily { readOriginal(daily) }
                return
            }
            switch recommendation.source {
            case .catalog:
                if let tale = ClassicsLibrary.shared.tale(id) { readClassic(tale) }
            case .original:
                if let daily = DailyStoryManager.shared.dailyStories.first(where: { $0.id == id })
                    ?? resolved.daily.flatMap({ $0.id == id ? $0 : nil }) { readOriginal(daily) }
            case nil:
                if let story = MPTonightSource.visibleStories().first(where: { $0.id == id }) {
                    read(story, fromStart: recommendation.isReread == true)
                }
            }
        case .readToday:
            guard !fromSurface else { return }
            // Bugün okundu: kart her zaman kitaplığa çağırır (24 Kasım 2026,
            // Batuhan: masal bitirmek bir olay, hemen yenisi önerilmez). Yazmak
            // isteyen "Masal yaz" dairesini ve mod satırlarını kullanır; ücretsiz
            // hak bitmişse onlar kilit penceresine gider (21 Kasım, A2).
            router.tab = .library
        }
    }

    /// Bugün yeni bir masal yazılabilir mi (ücretsizde günde bir; abonede hep).
    /// Bu akşamın kartı metnini ve düğmesini buna göre seçer. Karar
    /// `EntitlementPolicy`'de; bu yalnızca soru.
    var canWriteNewStoryToday: Bool { Self.canWriteNewStoryToday }

    /// Aynı soru, `MPAppState` örneği olmadan (`HomeFeedStore`).
    static var canWriteNewStoryToday: Bool {
        LiveEntitlementService.shared.evaluate(.unlimitedTextStories, usage: .plain).isAllowed
    }

    private func openSurfaceBook(_ link: MPSurfaceLink) {
        guard let child = ProfileManager.shared.currentProfile else { return }
        let classics = ClassicsLibrary.shared
        switch link {
        case .resumeBook(let id, .catalog), .recommendedBook(let id, .catalog):
            if case .resumeBook = link, classics.progress.entry(id)?.wasOpened != true { return }
            guard let tale = classics.tale(id), classics.canRecommend(tale) else { return }
            readClassic(tale)
        case .resumeBook(let id, .original), .recommendedBook(let id, .original):
            if case .resumeBook = link, classics.progress.entry(id)?.wasOpened != true { return }
            guard let daily = DailyStoryManager.shared.dailyStories.first(where: { $0.id == id }),
                  classics.canRecommend(daily) else { return }
            readOriginal(daily)
        case .resumeBook(let id, nil), .recommendedBook(let id, nil):
            guard let story = MPTonightSource.visibleStories().first(where: {
                $0.id == id && $0.isReadable && !$0.pages.isEmpty
            }) else { return }
            if story.childProfileID == nil,
               !story.isSolelyOwned(by: child, among: ProfileManager.shared.profiles) { return }
            read(story, fromStart: story.isFinished)
        case .tonight, .series, .sleep:
            break
        }
    }

    /// 26 · Uyku modu: çocuğun son uyku masalı, yoksa günün masalı; ikisi de
    /// yoksa uyku öncesi modunda yeni bir masal. Uyku modu kapalıyken (v1)
    /// "Uyku masalı yaz" penceresi.
    func openSleepMode() {
        guard MPFeatures.sleepMode else {
            showBedtimeSheet = true
            return
        }
        if let session = MPTonightSource.sleepSession() {
            MPBedtimeRoutine.shared.mark(.light, for: ProfileManager.shared.currentProfile?.id)
            sleepSession = session
        } else {
            startStoryCreation(mode: .bedtime)
        }
    }

    /// Widget, Live Activity ya da Siri'den gelen yer (FAZ 19). Hepsi çocuk
    /// alanında açılır: ebeveyn modundaysa önce çocuk moduna dönülür, açık
    /// bir tam ekran varsa ona dokunulmaz.
    func open(_ link: MPSurfaceLink, childID: UUID?) {
        router.enterChildMode()
        guard readerStory == nil, sleepSession == nil, !showStoryCreation else { return }
        router.sheet = nil
        showBedtimeSheet = false
        pendingBedtimeChoice = nil
        actionsStory = nil
        router.tab = .home
        switch link {
        case .tonight:
            openTonight(fromSurface: true)
        case .resumeBook, .recommendedBook:
            openTonight(fromSurface: true, matching: link)
        case .sleep:
            // Uyku modu v2'de; eski widget ve kısayol dokunuşları boşa düşmez.
            if MPFeatures.sleepMode { openSleepMode() } else { openTonight(fromSurface: true) }
        case .series:
            guard let childID else { return }
            SeriesManager.shared.refreshUnlocks(for: childID)
            if SeriesManager.shared.openSeries(for: childID) != nil { router.openKidPage(.series(childID)) }
        }
    }

    func read(_ story: Story, fromStart: Bool = false) {
        readSize = MPSettingsStore.shared.effectiveReadSize(forAge: ProfileManager.shared.currentProfile?.age)
        readerStartPage = fromStart ? 0 : nil
        readerListens = false
        readerVoiceChoice = nil
        readerStory = story
    }

    /// Kapaktaki "Kim okusun?" seçimi (vizyon planı düzen 9). `nil` seçilmedi:
    /// ayar ve "Dinle" geçerli. Seçim yalnızca bu okumaya ait, ayar değişmez.
    @Published var readerVoiceChoice: Bool?

    /// Bu okumada anlatıcı okusun mu.
    func readerShouldSpeak(settings: MPSettingsStore) -> Bool {
        readerVoiceChoice ?? (settings.readAloud || readerListens)
    }

    /// Okuyucu açılır açılmaz sesli okusun mu (Günlük detayındaki "Dinle").
    /// Okuyucu her açılışta sıfırlar.
    @Published var readerListens = false

    // MARK: - Günlük (FAZ 20)

    /// Bir Günlük masalını okuyucuda açar: seçili anlatımla, kaldığı yerden.
    func readClassic(_ tale: ClassicTale, listen: Bool = false, progress: ClassicProgressStore = .shared) {
        // Vitrin ücretsiz, bütün klasikler abonelikle (20 Kasım 2026).
        let showcase = ClassicsLibrary.shared.isInFreeShowcase(tale.id)
        unlock(.classicLibrary, usage: .classic(inShowcase: showcase)) { [self] in
            openClassic(tale, listen: listen, progress: progress)
        }
    }

    private func openClassic(_ tale: ClassicTale, listen: Bool, progress: ClassicProgressStore) {
        let narration = progress.narration(for: tale.id)
        let pageCount = tale.text(narration).pages.count
        progress.markOpened(tale.id, pageCount: pageCount, narration: narration)
        let entry = progress.entry(tale.id)
        let finished = entry?.isFinished ?? false
        let child = ProfileManager.shared.currentProfile
        var story = ClassicReading.story(
            for: tale, narration: narration, childID: child?.id, childName: "",
            savedPage: finished ? 0 : entry?.page)
        story.resumePage = finished ? nil : entry?.resumePage
        read(story, fromStart: finished)
        readerListens = listen
    }

    /// Günlük akışın kendi masalı (FAZ 15), Günlük'ün okuyucusunda.
    func readOriginal(_ daily: DailyStory, progress: ClassicProgressStore = .shared) {
        // Uyku vakti rafındaki Original ücretsiz, gerisi abonelikle (20 Kasım 2026).
        let showcase = ClassicsLibrary.shared.isInFreeShowcase(daily.id)
        unlock(.classicLibrary, usage: .classic(inShowcase: showcase)) { [self] in
            openOriginal(daily, progress: progress)
        }
    }

    private func openOriginal(_ daily: DailyStory, progress: ClassicProgressStore) {
        let child = ProfileManager.shared.currentProfile
        let draft = ClassicReading.story(for: daily, childID: child?.id, childName: "", savedPage: nil)
        progress.markOpened(daily.id, pageCount: draft.pages.count, narration: .soft)
        let entry = progress.entry(daily.id)
        let finished = entry?.isFinished ?? false
        var story = draft
        story.lastReadPage = finished ? 0 : entry?.page
        story.resumePage = finished ? nil : entry?.resumePage
        DailyStoryManager.shared.markAsRead(storyId: daily.id)
        read(story, fromStart: finished)
    }

    // Bildirim
    @Published var toast: MPToastMessage?

    // Okuyucu tercihleri (okuma yüzeyine özel — uygulama geneli tema yok)
    /// Kalıcı (FAZ 17): `MPSettingsStore.readTheme`'e yazılır.
    @Published var readTheme: MP.ReadTheme = MPSettingsStore.shared.readTheme {
        didSet { MPSettingsStore.shared.readTheme = readTheme }
    }
    /// Yazı boyutu diske yazılıyordu ama buraya hiç geri okunmuyordu: her
    /// açılışta `.normal`'a dönüyordu. Ayarlar'da "Büyük" yazarken okuyucunun
    /// normal boyutta açılması, kaydedilmiş bir tercihin hiç kaydedilmemiş
    /// olmasından daha kötü — ekran tercihi gösteriyor, uygulama uygulamıyor.
    @Published var readSize: MP.ReadSize = MPSettingsStore.shared.readSize

    // MARK: Eylemler

    func showToast(_ message: String, symbol: String = "checkmark", tone: MPToast.Tone = .calm) {
        withAnimation(MP.M.gated(MP.M.spring)) {
            toast = MPToastMessage(message: message, symbol: symbol, tone: tone)
        }
    }

    /// (+) butonu ve ana sayfa hero kartı yeni akışı baştan açar; ana
    /// sayfadaki bir mod kartı ise modu vererek ikinci adımdan.
    func startStoryCreation(mode: StoryMode? = nil, family: UUID? = nil, friend: String? = nil, zoomID: String? = nil) {
        // Sadece okuma rolündeki yetişkin aileye masal yazamaz (FAZ 18).
        guard AccountService.shared.canWriteFamily else {
            showToast(FamilyCopy.readOnly, symbol: "book")
            return
        }
        // E7: ücretsizde günde bir masal; Masal ailem'den açılan masal abonelikle.
        let open = { [self] in
            creationPreset = mode
            creationFamilyID = family
            creationFriendID = friend
            creationZoomID = zoomID
            showStoryCreation = true
        }
        unlock(.unlimitedTextStories) { [self] in
            guard let family else { open(); return }
            // Ücretsiz pay: Masal ailem'in ilk kişisi (20 Kasım 2026).
            unlock(.familyCast, usage: .using(position: familyPosition(of: family)), then: open)
        }
    }

    /// "Masal yaz"a dokununca yazma ekranı gerçekten açılacak mı: sıçrayış
    /// yalnızca o zaman oynar, kilit penceresinin ya da notun önüne geçmez.
    var opensStoryCreation: Bool {
        AccountService.shared.canWriteFamily && isUnlocked(.unlimitedTextStories)
    }

    func openPaywall() {
        pendingUnlock = nil
        showPaywall = true
    }

    /// Paywall'ı açtıran iş (değer önerisi 1, 26 Kasım 2026): ebeveyn Premium
    /// alınca aynı şeye yeniden dokunmak zorunda kalmasın. Paywall kapanınca
    /// yetki gerçekten açıldıysa iş kendiliğinden çalışır; satın alma yoksa,
    /// iptal ya da hata olduysa hiçbir şey olmaz.
    private var pendingUnlock: (capability: Capability, usage: EntitlementUsage, action: () -> Void)?

    /// `ContentView`'daki Paywall örtüsünün `onDismiss`'i çağırır.
    func paywallDismissed() {
        guard let pending = pendingUnlock else { return }
        pendingUnlock = nil
        guard isUnlocked(pending.capability, usage: pending.usage) else { return }
        pending.action()
    }

    /// Kilit penceresini açtıran iş. Aile pencereden planlara geçip Premium
    /// alırsa aynı iş çalışır; her yeni kilit bir öncekinin yerine geçer.
    private var lockedRequest: (capability: Capability, usage: EntitlementUsage, action: () -> Void)?

    /// Kilit penceresindeki "Büyükler için: planlara bak" (karar: Batuhan
    /// 26 Aralık 2026): önce pencere, sonra ebeveyn kapısı kapanır; fiyat ancak
    /// kapı geçilince görünür. Vazgeçilirse çocuk alanı olduğu gibi kalır.
    func openPlansFromLock() {
        let request = lockedRequest
        router.closeSheet { [weak self] in
            self?.router.requestGate {
                guard let self else { return }
                // Ebeveyn isteği burada gördü; Büyükler için'de ayrıca durmaz.
                MPLockedInterest.clear()
                self.openPaywall()
                self.pendingUnlock = request
            }
        }
    }

    // MARK: - Yetki kapısı (E7)

    /// Tek kapı: izin varsa iş çalışır. Yoksa çocuk alanında sakin kilit
    /// penceresi (satış ebeveyn kapısının arkasında), ebeveyn odasında paywall.
    /// Kararı yalnızca `EntitlementPolicy` verir.
    func unlock(_ capability: Capability, usage: EntitlementUsage = .plain,
                then action: @escaping () -> Void) {
        if isUnlocked(capability, usage: usage) { action(); return }
        if router.isParentMode {
            openPaywall()
            pendingUnlock = (capability, usage, action)
            return
        }
        lockedRequest = (capability, usage, action)
        if router.sheet == nil {
            router.sheet = .locked(capability)
        } else {
            // Açık bir sheet'in üstüne modal açılmaz: önce o kapanır.
            router.closeSheet { [weak self] in self?.router.sheet = .locked(capability) }
        }
    }

    /// Çocuğun Masal ailem'inde bu kişinin sırası (eklenme sırasıyla, 0'dan).
    /// Ücretsiz pay ilk kişiyi kapsar; bulunamayan kişi sona düşer.
    func familyPosition(of characterID: UUID) -> Int {
        guard let child = ProfileManager.shared.currentProfile else { return .max }
        let characters = FamilyCharacterStore().characters(for: child.id)
        return characters.firstIndex { $0.id == characterID } ?? .max
    }

    /// Görünümün kilit glifi için: karar değil, gösterim.
    func isUnlocked(_ capability: Capability, usage: EntitlementUsage = .plain) -> Bool {
        LiveEntitlementService.shared.evaluate(capability, usage: usage).isAllowed
    }

}

// MARK: - İlk kurulum karşılaması
//
// İlk profil, ContentView (ve dolayısıyla MPAppState) daha var olmadan
// oluşturuluyor; toast'ı taşımak için küçük bir bayrak kullanılır.

enum MPWelcome {
    static let introSeenKey = "mp_intro_seen"
    static let beginFirstStoryKey = "mp_beginFirstStory"

    static func shouldShowIntro(onboardingDone: Bool, enabled: Bool, defaults: UserDefaults = .standard) -> Bool {
        enabled && !onboardingDone && !defaults.bool(forKey: introSeenKey) && !defaults.bool(forKey: "mp_splash_seen")
    }

    static func consumeFirstStory(defaults: UserDefaults = .standard) -> Bool {
        guard defaults.bool(forKey: beginFirstStoryKey) else { return false }
        defaults.removeObject(forKey: beginFirstStoryKey)
        return true
    }

    static let pendingKey = "mp_pendingWelcomeName"
    /// İlk masal bitip okuyucu kapandı (Faz 8): "önce masal" sırasında girişin
    /// zamanı ve hatırlatma sorusunun anı.
    static let firstStoryDoneKey = "mp_firstStoryDone"

    /// "Önce masal" sırası biter: kapı hesap oluşturmaya geçer.
    static func markFirstStoryDone(defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: firstStoryDoneKey)
    }
    /// "Önce masal": çocuk ilk masalın sonunda "Bir masal daha" dedi, giriş araya
    /// girdi. Girişten sonra ikinci masal açılır.
    static let continueAfterSignInKey = "mp_continueAfterSignIn"
    /// "Önce masal": dönen ebeveyn karşılamada "Hesabım var" dedi; ad sorulmadan
    /// girişe gidilir, çocuklar hesaptan gelir.
    static let signInFirstKey = "mp_signInFirst"

    /// Girişten sonra bekleyen "Bir masal daha" isteğini okuyup temizler.
    static func consumeContinue() -> Bool {
        let d = UserDefaults.standard
        guard d.bool(forKey: continueAfterSignInKey) else { return false }
        d.removeObject(forKey: continueAfterSignInKey)
        return true
    }

    /// Bekleyen karşılama adını okuyup temizler.
    static func consume() -> String? {
        let d = UserDefaults.standard
        guard let name = d.string(forKey: pendingKey), !name.isEmpty else { return nil }
        d.removeObject(forKey: pendingKey)
        return name
    }
}
