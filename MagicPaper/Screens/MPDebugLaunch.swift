import Foundation

#if DEBUG
/// Simülatörde ekran görüntüsü için başlatma kancaları (yalnızca DEBUG).
///
/// `xcrun simctl launch <cihaz> <paket> -mpDemo YES -mpStartParent YES`
/// - `mpDemo`: karşılama geçilmiş sayılır, giriş bu açılış için ertelenir,
///   profil yoksa örnek bir çocuk ("İrem", 6) kurulur.
/// - `mpStartParent`: uygulama ebeveyn alanında açılır.
/// - `mpStartTab`: `home`, `gunluk`, `library` ya da `corner`.
/// - `mpParentTab`: `overview` ya da `settings`.
/// - `mpParentRoute`: ebeveyn alt sayfası, ör. `evening`, `account`, `bookExport` (FAZ 18).
/// - `mpParentCode`: büyük şifresi bu dört rakam sayılır, Anahtar Zinciri'ne yazılmaz
///   (UI testleri, 23 Aralık).
/// - `mpForgetFirstStory`: kayıtlı "ilk masal okundu" bilgisi açılışta silinir (UI testleri).
///   `-mp_firstStoryDone NO` yazılmaz: başlatma argümanı uygulamanın sonradan yazdığı
///   değeri de örter, ilk masaldan sonra girişe geçilmez.
/// - `mpDesignSystemCatalog`: canlı bileşen kataloğunu açar; `mpDemo` gerekmez.
/// - `mpDemoLibrary`: kitaplığa örnek masallar ve açılmış klasikler (yalnızca
///   kitaplık boşsa; kitaplık ekran görüntüleri için, 20 Ekim).
/// - `mpOpenAllTales`: Masallar'daki plan kilidi kalkar; argümanla bir kez verilince kalıcı olur, `NO` ile geri alınır (29 Aralık).
/// - `mpDemoWorld`: tepe dünyasındaki sayfaların örnek çocuğu (26 Aralık): `full` ise "Defne",
///   okunmuş masallar, çıkartmalar, yerler, kelimeler, aile ve bu haftanın akşamlarıyla;
///   `empty` ise hiçbir şeyi olmayan "Ada". Var olan çocuğa dokunmaz.
/// - `mpOpenPaywall`: açılışta abonelik ekranını açar (CI ekran görüntüleri, 18 Kasım).
/// - `mpReaderPreview`: okuyucuyu hazır bir masalla açar: `day`, `night`, `older`, `lantern`, `picture`;
///   `mpReaderPage` sayfayı seçer (25 Aralık). `mpReaderStays`: kontroller çekilmez.
/// - `mpBadgeSample`: Rozetlerim'de yarısı kazanılmış örnek defter; `mpBadgeScreen`: bir yer
///   (`stories`, `secret`…), bir rozetin kartı (rozet kimliği) ya da `stars` açık (25 Aralık).
/// - `mpHomeScene`: ana sayfa çayırının saati: `sabah`, `gunduz`, `aksam`, `gece` (26 Aralık).
/// - `mpDemoAge`: örnek çocuğun yaşı (varsayılan 6; okul öncesi yol için 5, 27 Kasım).
enum MPDebugLaunch {
    private static var defaults: UserDefaults { .standard }

    static var designSystemCatalog: Bool { defaults.bool(forKey: "mpDesignSystemCatalog") }
    enum OnboardingPreview: String { case signIn, consent }

    static var onboardingPreview: OnboardingPreview? {
        defaults.string(forKey: "mpOnboardingPreview").flatMap(OnboardingPreview.init(rawValue:))
    }

    static var introReduceMotion: Bool? {
        defaults.bool(forKey: "mpIntroReduceMotion") ? true : nil
    }

    /// `mpOnboardingStep`: ilk açılışın bir durağı (0 karşılama ... 3 arkadaş), örnek
    /// cevaplarla, yerine oturmuş.
    static var onboardingStep: OnboardingStep? {
        defaults.string(forKey: "mpOnboardingStep").flatMap(Int.init).flatMap(OnboardingStep.init(rawValue:))
    }

    /// `mpOnboardingStill`: ilk açılışta süren hareketler kapalı (UI testleri).
    static var onboardingStill: Bool { defaults.bool(forKey: "mpOnboardingStill") }

    /// `mpIntroFilm`: `mpOnboardingStill` açıkken de intro filmi oynar (filmin UI testi).
    static var introFilm: Bool { defaults.bool(forKey: "mpIntroFilm") }

    static var isDemo: Bool { defaults.bool(forKey: "mpDemo") }
    static var startsInParent: Bool { defaults.bool(forKey: "mpStartParent") }
    static var startTab: MPTab? { defaults.string(forKey: "mpStartTab").flatMap(MPTab.init(rawValue:)) }
    static var parentTab: MPParentTab? { defaults.string(forKey: "mpParentTab").flatMap(MPParentTab.init(rawValue:)) }
    static var parentCode: String? { defaults.string(forKey: "mpParentCode") }
    static var demoLibrary: Bool { defaults.bool(forKey: "mpDemoLibrary") }
    static var homeScene: HomeScenePhase? {
        defaults.string(forKey: "mpHomeScene").flatMap(HomeScenePhase.init(rawValue:))
    }
    static var opensAllTales: Bool { openAllTalesStored }
    /// Argümanla bir kez açılınca değer kalıcı yazılır: telefonda uygulama sonra simgeden açılır, argüman gelmez.
    private static let openAllTalesStored: Bool = {
        let on = defaults.bool(forKey: "mpOpenAllTales")
        if ProcessInfo.processInfo.arguments.contains("-mpOpenAllTales") { defaults.set(on, forKey: "mpOpenAllTales") }
        return on
    }()
    static var opensPaywall: Bool { defaults.bool(forKey: "mpOpenPaywall") }
    /// `mpOpenAvatarPicker`: "Profilini düzenle" açık (CI ekran görüntüleri, 23 Kasım).
    static var opensAvatarPicker: Bool { defaults.bool(forKey: "mpOpenAvatarPicker") }
    /// `mpOpenMenu`: ana sayfanın menüsü açık; `mpOpenJourney`: Okuma yolculuğum (23 Kasım).
    static var opensMenu: Bool { defaults.bool(forKey: "mpOpenMenu") }
    static var opensJourney: Bool { defaults.bool(forKey: "mpOpenJourney") }
    /// `mpOpenKidPage`: menünün bir sayfası açık (badges, stickers, newWords,
    /// storyMap, family, decor; CI ekran görüntüleri, 23 Kasım).
    static var kidPage: String? { defaults.string(forKey: "mpOpenKidPage") }
    /// `-mpRagiEnding YES -mpBadgeEnding firstStory`: örnek masal sonunda bu rozet dikilir ve yerine uçar.
    static var badgeEnding: MPBadge? {
        defaults.string(forKey: "mpBadgeEnding").flatMap { id in MPBadgeCatalog.all.first { $0.id == id } }
    }
    static var badgeScreen: String? { defaults.string(forKey: "mpBadgeScreen") }
    /// Kademeli yerlerde ilk katlar, ötekilerde rozetlerin yarısı; bir özel gün.
    @MainActor
    static func badgeSample(stories: [Story]) -> MPBadgeLedger? {
        guard defaults.bool(forKey: "mpBadgeSample") else { return nil }
        var ledger = MPBadgeLedger()
        // Masal anıların: üç masal, ilki iki ayrı gün.
        for (i, story) in (stories.prefix(3) + stories.prefix(1)).enumerated() {
            ledger.recordFinished(MPBadgeStore.facts(for: story), at: Date(timeIntervalSince1970: 1_793_000_000 + Double(i) * 172_800))
        }
        ledger.earned = [:]
        ledger.earnedWith = [:]
        for family in MPBadgeFamily.allCases {
            let badges = MPBadgeCatalog.badges(in: family)
            for (i, badge) in badges.prefix(family == .special ? 1 : (badges.count + 1) / 2).enumerated() {
                ledger.earned[badge.id] = Date(timeIntervalSince1970: 1_793_000_000 + Double(i) * 172_800)
            }
        }
        ledger.awardStarLevels(score: MPStarLevel.all[4].threshold)
        return ledger
    }
    /// Ragi'nin hareket ve ses vitrini (`RagiStudioView`); önizleme videosu buradan kaydedilir.
    static var ragiStudio: Bool { defaults.bool(forKey: "mpRagiStudio") }
    /// Kontroller kendiliğinden çekilmez: yavaş makinede test düğmeyi bulsun.
    static var readerStays: Bool { defaults.bool(forKey: "mpReaderStays") }
    static var readerPreview: ReaderPreviewView.Kind? {
        defaults.string(forKey: "mpReaderPreview").flatMap(ReaderPreviewView.Kind.init(rawValue:))
    }
    static var parentRoute: MPParentRoute? { defaults.string(forKey: "mpParentRoute").flatMap(MPParentRoute.init(debugName:)) }

    /// Kapı ilk kez okunmadan, uygulama açılırken çağrılır.
    static func forgetFirstStoryIfAsked() {
        guard defaults.bool(forKey: "mpForgetFirstStory") else { return }
        defaults.removeObject(forKey: MPWelcome.firstStoryDoneKey)
    }

    @MainActor
    static func applyBeforeGate() {
        guard isDemo else { return }
        let profiles = ProfileManager.shared
        if profiles.profiles.isEmpty {
            let age = defaults.integer(forKey: "mpDemoAge")
            profiles.createProfile(name: "İrem", age: age > 0 ? age : 6, profileType: .child)
        }
        if let world = defaults.string(forKey: "mpDemoWorld") { enterWorld(full: world == "full") }
        profiles.hasCompletedOnboarding = true
        AccountService.shared.deferredSignIn = true
        if demoLibrary { seedLibrary(for: profiles.currentProfile) }
    }

    @MainActor
    private static func enterWorld(full: Bool) {
        let profiles = ProfileManager.shared
        let name = full ? "Defne" : "Ada"
        let child = profiles.profiles.first { $0.name == name }
            ?? profiles.createProfile(name: name, age: 6, profileType: .child)
        profiles.switchProfile(to: child)
        if full {
            seedWorld(for: child)
            // En yeni çıkartma albüm açılınca yapışsın.
            MPStickerNews.shared.mark(child.id)
        }
        MPStreak.shared.activate(profileID: child.id)
    }

    /// Bitmiş altı masal (dört yer), yedi kelime, dört kişilik aile, haftanın bugüne kadarki akşamları.
    @MainActor
    private static func seedWorld(for child: UserProfile) {
        let library = StoryGenerationManager.shared
        let today = Calendar.current.startOfDay(for: Date())
        let day = DateFormatter()
        day.calendar = Calendar(identifier: .gregorian)
        day.locale = Locale(identifier: "en_US_POSIX")
        day.dateFormat = "yyyy-MM-dd"
        let evenings = [0, 1, 3, 4].compactMap { Calendar.current.date(byAdding: .day, value: -$0, to: today) }
        defaults.set(evenings.map(day.string), forKey: MPStreak.daysKey(for: child.id))
        guard !library.stories.contains(where: { $0.belongs(to: child) }) else { return }

        let samples: [(title: String, mode: String, world: String, setting: String, word: String, meaning: String)] = [
            ("Defne ve Kayıp Fener", "adventure", "orman", "setting_forest_001", "fener", "Karanlıkta yolu aydınlatan, elde taşınan ışık."),
            ("Kumdaki İzler", "adventure", "deniz", "setting_beach_001", "midye", "Denizde yaşayan, iki kabuklu küçük canlı."),
            ("Dağın Yankısı", "learning", "kar", "setting_mountain_001", "yankı", "Sesin bir yere çarpıp geri gelmesi."),
            ("Kestane Toplama Günü", "adventure", "orman", "setting_forest_001", "sepet", "İçine bir şeyler konan, örme taşıma kabı."),
            ("Pazarda Bir Sabah", "learning", "ciftlik", "setting_market_001", "tezgâh", "Satılacak şeylerin dizildiği uzun masa."),
            ("Uyuyan Köprü", "bedtime", "peri", "setting_bridge_001", "ırmak", "Denize doğru akan büyük akarsu."),
        ]
        for (index, sample) in samples.enumerated() {
            var story = Story(title: sample.title, childName: child.name, childProfileID: child.id,
                              theme: .fantasy, language: .turkish, status: .completed,
                              pages: (0..<5).map { StoryPage(title: "", text: "\(child.name) yola çıktı. Sayfa \($0 + 1).", imagePrompt: "") })
            story.origin = StoryOrigin(seed: "world-\(index)", storyIdeaID: nil, blueprintID: "demo", settingID: sample.setting,
                                       companionID: index % 2 == 0 ? "companion_bear_001" : "companion_fox_pilot_001",
                                       discoveryID: "demo", fingerprint: "world-\(index)",
                                       catalogVersion: "demo", worldID: sample.world, modeID: sample.mode,
                                       selectionStrategy: "direct", ageBand: "5-6")
            story.pages[0].text = "\(child.name) durdu, baktı. Orada bir \(sample.word) vardı."
            story.pages[0].words = [StoryWord(id: "world_\(index)", term: sample.word, meaning: sample.meaning, surface: sample.word)]
            // En yenisi yarım: "Kaldığın yerden" de dolu görünür.
            story.lastReadPage = index == samples.count - 1 ? 2 : 4
            let read = evenings[min(index, evenings.count - 1)].addingTimeInterval(Double(20 - index) * 60)
            // İkisi önceki aydan: albümün çevrilecek sayfası olsun.
            let date = (3...4).contains(index) ? read.addingTimeInterval(-32 * 86_400) : read
            story.createdAt = date
            story.lastReadAt = date
            library.addStoryToLibrary(story)
        }
        // Listem: bir kendi masalı, bir seri, bir klasik.
        let listed = [library.stories.first { $0.belongs(to: child) && $0.title == samples[1].title }?.id,
                      ClassicsLibrary.shared.catalog.series.first?.id,
                      ClassicsLibrary.shared.items(in: .klasikler).first?.id]
        for id in listed.compactMap({ $0 }) where !MPFavorites.shared.contains(id) { MPFavorites.shared.toggle(id) }
        let family: [(String, FamilyRelation)] = [
            ("Can", .sibling), ("Elif", .friend), ("Pamuk", .animal(kindID: "family_animal_cat")), ("Bulut", .imaginary),
        ]
        for (index, member) in family.enumerated() {
            try? FamilyCharacterStore().save(FamilyCharacter(childID: child.id, name: member.0, relation: member.1,
                                                             createdAt: today.addingTimeInterval(Double(index))))
        }
    }

    /// Her moddan birkaç masal (biri yarım, biri seri bölümü) ve üç klasik.
    @MainActor
    private static func seedLibrary(for profile: UserProfile?) {
        let library = StoryGenerationManager.shared
        guard let profile, !library.stories.contains(where: { $0.belongs(to: profile) }) else { return }
        let samples: [(String, String, String, Int?, Int?)] = [
            ("İrem ve Uykucu Ay", "bedtime", "kar", 2, nil),
            ("Yıldız Toplayan Kedi", "bedtime", "uzay", nil, nil),
            ("Bulutların Ninnisi", "bedtime", "peri", nil, nil),
            ("Yıldızlar Neden Parlar?", "learning", "uzay", nil, nil),
            ("Arıların Gizli Dili", "learning", "ciftlik", 1, nil),
            ("Ormandaki Gizli Yol", "adventure", "orman", nil, 2),
            ("Denizaltı Dostları", "adventure", "deniz", nil, nil),
            ("Dinozor Vadisi", "adventure", "dinozor", nil, nil),
        ]
        for (index, sample) in samples.enumerated() {
            var story = Story(title: sample.0, childName: profile.name, childProfileID: profile.id,
                              theme: .fantasy, language: .turkish, status: .completed,
                              pages: (0..<5).map { StoryPage(title: "", text: "Bir varmış, bir yokmuş. Sayfa \($0 + 1).",
                                                             imagePrompt: "") })
            story.origin = StoryOrigin(seed: "demo-\(index)", storyIdeaID: nil, blueprintID: "demo", settingID: "demo",
                                       companionID: "demo", discoveryID: "demo", fingerprint: "demo-\(index)",
                                       catalogVersion: "demo", worldID: sample.2, modeID: sample.1,
                                       selectionStrategy: "direct", ageBand: "5-6")
            story.origin?.seriesEpisode = sample.4
            story.createdAt = Date().addingTimeInterval(-Double(index) * 86_400)
            if let page = sample.3 {
                // Yeni kelimelerim için okunmuş ilk sayfaya bir sözlük kelimesi (21 Ekim).
                story.pages[0].text = "Gece oldu. \(profile.name) feneri yakıp usulca bahçeye çıktı. Ay gülümsedi."
                story.pages[0].words = [
                    StoryWord(id: "demo_fener_\(index)", term: index == 0 ? "fener" : "usulca",
                              meaning: index == 0 ? "Karanlıkta yolu aydınlatan, elde taşınan küçük ışık."
                                                  : "Kimseyi uyandırmadan, yavaşça ve sessizce.",
                              surface: index == 0 ? "feneri" : "usulca"),
                ]
                story.lastReadPage = page
                story.lastReadAt = Date().addingTimeInterval(-Double(index) * 3_600)
            }
            library.addStoryToLibrary(story)
        }
        let progress = ClassicProgressStore.shared
        for tale in ClassicsCatalog.bundled.standaloneTales.prefix(3) {
            progress.markOpened(tale.id, pageCount: tale.soft.pages.count, narration: .soft)
        }
        if let first = ClassicsCatalog.bundled.standaloneTales.first {
            progress.saveProgress(first.id, page: 1)
        }
    }
}
#endif
