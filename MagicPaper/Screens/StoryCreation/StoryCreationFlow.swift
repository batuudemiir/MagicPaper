import SwiftUI
import StoryEngine
import OSLog

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.magicpaper.kids", category: "StoryCreation")

/// The story creation experience: an intent, then a story.
///
/// Replaces the four-step wizard, which asked for a child, a type, a direction,
/// a world, a companion, and finally whether the story should be illustrated —
/// six decisions that made the product feel like a form.
///
/// The one required decision is the **mode** — Uyku öncesi, Yeni şeyler
/// öğrenelim, Maceraya çıkalım — tapped once, no "Devam et". Then "Masalda kimler
/// olsun?". "Bana sürpriz yap" skips that step and writes the story: that is what
/// a surprise means (karar 7 Kasım 2026).
///
/// Fikir kartları adımı ("Bir gizemin peşine düşelim", "Bana bırak") 21 Ekim
/// 2026'da kaldırıldı. Bayrağın arkasında uyuyordu ve bayrak bir cihazda
/// açık kaldığı için üründen çıkmış sayılan bir ekran telefonda görünüyordu:
/// kapalı bir özellik, silinmiş bir özellik değildir. Motorun fikir yapısı
/// (`CatalogStoryIdea`, `origin.storyIdeaID`) yerinde kaldı — kaydedilmiş
/// masallar onu saklıyor ve temizliği ayrı bir iş.
///
/// A mode chosen on the home screen opens the flow at its second step: the
/// parent has already made the first decision there. "Back" then returns to
/// the modes, so it is never a dead end. The decisions themselves live in
/// `StoryCreationSteps`.
///
/// The child is not a step: the app already has a current profile, and a home
/// with two children changes it in one line (`CreationChildPicker`).
struct StoryCreationFlow: View {

    /// Where the flow is. Linear on purpose — one decision per screen, which is
    /// also what makes it usable by a child later (§27).
    private enum Phase: Equatable {
        /// "Masal kimin için?": yalnızca açıklama ekranından "başka bir çocuk seç".
        case child
        /// Bu çocuğun yaşı için masal yazılmamış (C turu, 21 Ekim 2026).
        ///
        /// Akışın sonu değil bir dalı: desteklenen başka bir çocuk varsa
        /// oraya dönülebiliyor.
        case unsupportedAge
        case mode
        /// "Neyi öğrenelim?" / "Nereye gidelim?" (19 Kasım 2026): yalnızca
        /// modun konusu varken.
        case topic
        case companion
        /// "Önce arkadaş" yolu: tepe dünyası (26 Kasım 2026, Batuhan K1-K4;
        /// 23 Aralık 2026'dan beri her yaşta). Kim gelsin? → Ne yapalım? →
        /// varsa konu; hangi adımda olduğu `littlePath`'te. Beşliden kimse bu
        /// çocuğa yazılamıyorsa akış eski `.mode` sırasında kalır.
        case little, littleTopic
        /// 21 · Masal yazılıyor; masal hazır olunca aynı ekranda "Masalı oku".
        case preparing
        /// Okuyucu akışın *içinde* açılır.
        ///
        /// Eskiden kapak `app.readerStory`'yi kurup kendi tam ekran sunumunu
        /// kapatıyordu, `ContentView` de ikinci bir tam ekran sunum açıyordu.
        /// Üst üste geçen iki tam ekran sunum, içlerinde ne animasyonlanırsa
        /// animasyonlansın, kitabın açılması gibi hissettirilemez. Aynı görünüm
        /// ağacında olunca kâğıt kesintisiz kalabiliyor (§13).
        case reading(Story)
        case failed
    }

    @EnvironmentObject private var app: MPAppState
    @Environment(\.dismiss) private var dismiss

    @ObservedObject private var profileManager = ProfileManager.shared
    @ObservedObject private var storyManager = StoryGenerationManager.shared

    @State private var phase: Phase
    /// The story built during `.preparing`, read once "Masalı oku" is tapped.
    @State private var preparedStory: Story?
    @State private var preparationTask: Task<Void, Never>?
    /// What the masal atölyesi shows about `preparedStory`.
    @State private var preparationFacts: PreparationFacts?
    /// Why the last attempt failed (43 shows a calmer sentence for safety).
    @State private var failureReason: StoryFailureReason?
    /// Always one of the three modes once past step 1 — a surprise is resolved
    /// the moment it is chosen, so the companion step can already fit it.
    @State private var chosenMode: StoryMode?
    @State private var strategy: StorySelectionStrategy = .direct
    @State private var chosenCompanionID: String?
    /// Alt kategori (`CatalogStoryTopic` kimliği); nil "farketmez". "Kimler"
    /// adımında isteğe bağlı (karar: 7 Kasım 2026).
    @State private var chosenTopicID: String?
    /// Modun konuları, mod ya da çocuk değişince bir kez: katalogu tarar.
    @State private var topicChoices: [StoryTopicChoice] = []
    /// Özel günler (E6): bu çocuğun bugün etkin ve bu modda yazılabilen günleri.
    @State private var occasionChoices: [SpecialDayKind] = []
    @State private var chosenOccasion: SpecialDayKind?
    /// Bu masalın yazılacağı çocuk. Akışa özel: aktif profili değiştirmez.
    @State private var chosenProfileID: UUID?
    /// Masal ailem (FAZ 11). Chosen on the companion step, optional, one at
    /// most. A surprise picks the mode, never the cast: this survives it.
    @State private var chosenFamilyID: UUID?
    /// "Kim gelsin?"te Masal ailem'den biri seçildi (11 Aralık 2026):
    /// sonra yalnızca onu taşıyabilen modlar ve varsa konu sorulur, arkadaş
    /// yeniden sorulmaz.
    @State private var familyFromFriendStep = false
    @State private var familyCharacters: [FamilyCharacter] = []
    @State private var showsFamilyEditor = false
    /// Relations the chosen mode can carry for this child, computed once per
    /// mode rather than on every redraw: it walks every blueprint.
    @State private var familyRelations: Set<FamilyRelationKind> = []
    /// "Önce arkadaş" yolu ve onu besleyen listeler.
    @State private var littlePath = StoryCreationSteps.LittlePath()
    /// Bu çocuğa yazılabilen arkadaşlar; boşsa yol yok.
    @State private var worldFriends: [CompanionChoice] = []
    /// Seçilen tür ve arkadaşla gerçekten yazılabilen özel günler.
    @State private var worldOccasions: [SpecialDayKind] = []
    /// Tepe dünyasının son hâli: masal yazılıyor ekranı oradan sürer.
    @State private var opening: CreationOpening?

    /// Ana sayfadaki tür kartı ve Masal ailem sayfasındaki kişi.
    private let preset: StoryMode?
    private let presetFamilyID: UUID?
    /// Ana sayfadaki günün konuğu.
    private let presetFriendID: String?

    /// Bu masalın çocuğu: akışta seçildiyse o, yoksa aktif profil.
    ///
    /// Akışın her yeri (yaş bandı, ad, Masal ailem, kaydetme) bunu okur; aktif
    /// profil hiç değişmez. Büyük kardeşe masal yazdırmak uygulamanın geri
    /// kalanını büyük kardeşe çevirmemeli.
    private var profile: UserProfile? {
        chosenProfileID.flatMap { id in profileManager.profiles.first { $0.id == id } }
            ?? profileManager.currentProfile
    }

    private var profiles: [UserProfile] { profileManager.profiles }

    /// Adımların biçimi (`KidLevel`): okul öncesi çocukta resimli karolar.
    /// Ebeveyn alanında yazılan masalda hep yazılı adımlar: orada seçen ebeveyn
    /// ve konu ile "Yeni karakter" yalnızca o adımlarda var.
    private var level: KidLevel {
        app.router.isParentMode ? .big : (profile?.kidLevel ?? .big)
    }

    /// - Parameter preset: a mode already chosen on the home screen.
    /// - Parameter family: a Masal ailem character chosen on 14.
    /// - Parameter friend: ana sayfada "Birlikte yazalım" denen arkadaş; bu çocuğa
    ///   yazılamıyorsa yok sayılır ve akış "Kim gelsin?"den başlar.
    init(preset: StoryMode? = nil, family: UUID? = nil, friend: String? = nil) {
        self.preset = preset
        presetFamilyID = family
        presetFriendID = friend
        _chosenFamilyID = State(initialValue: family)
        let age = ProfileManager.shared.currentProfile?.age ?? AgeBandResolver.mvp.upperBound
        let available = StoryChoiceSources.current.availableModes(forAge: age)
        // Yaş kapısı moddan önce: desteklenmeyen bir bantta mod sormak,
        // cevabı hiçbir şeye yaramayacak bir soru sormaktır.
        let supported = StoryCreationSteps.supportsAge(
            age, authored: StoryChoiceSources.current.authoredBands())

        // Dünya kurulabiliyorsa ilk kareden orada başlanır; eski adım bir kare
        // çizilip arkadaş listesini boşuna hesaplamaz.
        let worldMode = preset.flatMap { available.contains($0) ? $0 : nil }
        let friends = supported ? StoryChoiceSources.current.worldFriends(age: age, mode: worldMode) : []
        if StoryCreationSteps.usesWorld(friends: friends) {
            _worldFriends = State(initialValue: friends)
            _littlePath = State(initialValue: StoryCreationSteps.LittlePath(
                presetMode: worldMode, friendID: friends.first { $0.id == friend }?.id))
            _phase = State(initialValue: .little)
            _chosenProfileID = State(initialValue: ProfileManager.shared.currentProfile?.id)
            // Tekerlek koltukları ilk karede sayar: Masal ailem de o karede hazır olmalı.
            _familyCharacters = State(initialValue: ProfileManager.shared.currentProfile
                .map { FamilyCharacterStore().characters(for: $0.id) } ?? [])
            return
        }

        switch StoryCreationSteps.openingPhase(preset: preset, available: available) {
        case .mode:
            _phase = State(initialValue: supported ? .mode : .unsupportedAge)
            _chosenMode = State(initialValue: nil)
        case .companion(let mode):
            let topics = StoryChoiceSources.current.topicChoices(forAge: age, mode: mode)
            _topicChoices = State(initialValue: topics)
            _phase = State(initialValue: supported ? (topics.isEmpty ? .companion : .topic) : .unsupportedAge)
            _chosenMode = State(initialValue: supported ? mode : nil)
        }
        _chosenProfileID = State(initialValue: ProfileManager.shared.currentProfile?.id)
    }

    var body: some View {
        VStack(spacing: 0) {
            if showsHeader && worldStage == nil {
                header
                // Ücretsiz hak notu yalnızca ebeveyn modunda (`freeStoryNote`):
                // çocuk alanında sayı ve geri sayım yok (CLAUDE.md, 20 Kasım 2026).
                if let freeStoryNote {
                    Text(freeStoryNote)
                        .mpText(.footnote)
                        .foregroundStyle(MPColor.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, MPSpacing.screenH)
                }
            }
            if let worldStage { world(worldStage) } else { content }
        }
        // Zemin ana sayfayla aynı düz beyaz (22 Ekim 2026).
        .background(MPColor.backgroundSurface.ignoresSafeArea())
        .animation(MP.M.gated(MP.M.page), value: phase)
        .overlay {
            if showsFamilyEditor, let profile {
                FamilyCharacterEditor(
                    childID: profile.id,
                    childName: profile.name,
                    source: source,
                    onClose: { showsFamilyEditor = false },
                    onSaved: { character in
                        reloadFamily()
                        // Just made for this story, so it comes along —
                        // unless this mode cannot carry its relation.
                        if familyRelations.contains(character.relation.kind) {
                            chosenFamilyID = character.id
                        }
                        showsFamilyEditor = false
                    }
                )
                .transition(.opacity)
            }
        }
        .animation(MP.M.gated(MP.M.easeOut), value: showsFamilyEditor)
        .onAppear {
            reloadFamily()
            refreshFamilyRelations()
            enterWorldIfPossible()
        }
        // Açılışta hazırlandı; başka yaştaki kardeş seçilince onunki de hazırlanır.
        .task(id: age) { await OfflineStoryService.shared.warmChoices(forAge: age) }
        .onDisappear { preparationTask?.cancel() }
        .onChange(of: chosenMode) { _, _ in refreshFamilyRelations() }
        .onChange(of: chosenProfileID) { _, _ in
            chosenFamilyID = nil
            reloadFamily()
            refreshFamilyRelations()
            if phase == .little { phase = .mode }
            if phase == .mode && !supportsChosenChild { phase = .unsupportedAge }
            enterWorldIfPossible()
        }
    }

    /// Akış açılırken ve çocuk değişince tepe dünyasına geçer: her yaşta,
    /// ebeveyn alanında ve ana sayfadaki tür kartından da (karar: 23 Aralık
    /// 2026, Batuhan). Beşliden kimse yazılamıyorsa eski adımlar kalır.
    private func enterWorldIfPossible() {
        // Tür kartıyla açılış: dünya kurulamazsa konu ya da arkadaş adımı ekranda kalır.
        let openedFromCard = preset != nil && !familyFromFriendStep
        switch phase {
        case .mode: break
        case .topic where openedFromCard, .companion where openedFromCard: break
        default: return
        }
        worldFriends = source.worldFriends(age: age, mode: worldPreset)
        guard StoryCreationSteps.usesWorld(friends: worldFriends) else { return }
        littlePath = StoryCreationSteps.LittlePath(presetMode: worldPreset)
        chosenMode = nil
        opening = nil
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { phase = .little }
    }

    /// A mode change can make the chosen character's relation unavailable.
    /// The selection is cleared then, visibly (the chip is no longer
    /// selected), rather than kept and dropped silently at "Başla".
    private func refreshFamilyRelations() {
        familyRelations = Set(source.availableFamilyRelations(mode: chosenMode, age: age))
        topicChoices = chosenMode.map { source.topicChoices(forAge: age, mode: $0) } ?? []
        occasionChoices = Self.occasionChoices(
            active: profile.map { SpecialDayStore().activeKinds(for: $0.id) } ?? [],
            writable: chosenMode.map { source.occasionChoices(forAge: age, mode: $0) } ?? [])
        if let chosen = chosenOccasion, !occasionChoices.contains(chosen) { chosenOccasion = nil }
        if let character = familyCharacters.first(where: { $0.id == chosenFamilyID }),
           !familyRelations.contains(character.relation.kind) {
            chosenFamilyID = nil
        }
    }

    private func reloadFamily() {
        familyCharacters = profile.map { FamilyCharacterStore().characters(for: $0.id) } ?? []
        if let id = chosenFamilyID, !familyCharacters.contains(where: { $0.id == id }) {
            chosenFamilyID = nil
        }
    }

    /// Başlık yalnızca seçim adımlarında: okuyucu, masal yazılıyor ve hata
    /// ekranlarının kendi düzeni var.
    private var freeStoryNote: String? {
        let entitlements = LiveEntitlementService.shared
        guard app.router.isParentMode, !entitlements.snapshot.plan.isPaid else { return nil }
        switch entitlements.evaluate(.unlimitedTextStories) {
        case .allowedUsingTrial(let remaining):
            return "\(remaining) deneme hakkın var. Bu masal 1 hak kullanır."
        case .allowed:
            let hours = Int(EntitlementPolicy.freeTextStoryCooldownHours)
            return "Bu masalı ücretsiz yazabilirsin. Bir sonraki ücretsiz hak \(hours) saat sonra açılır."
        case .allowedUsingQuota, .denied:
            return nil
        }
    }

    private var showsHeader: Bool {
        switch phase {
        case .child, .mode, .topic, .companion: return true
        // Açıklama ekranının kendi kapatma düğmesi var; adım noktaları ise
        // yanlış olurdu, çünkü bu bir adım değil, akışın durduğu yer.
        default: return false
        }
    }

    // MARK: - Chrome

    /// Solda geri/kapat, ortada ince ilerleme çizgisi (22 Ekim 2026). "Adım
    /// 2 / 3" yazısı kalktı; VoiceOver aynı cümleyi okumaya devam ediyor.
    private var header: some View {
        ZStack {
            if let step = stepIndex {
                HStack(spacing: MPSpacing.xs) {
                    ForEach(0..<stepLabels.count, id: \.self) { i in
                        Capsule()
                            .fill(i <= step ? MPColor.actionPrimary : MPColor.borderKid)
                            .frame(height: MPSpacing.xxs)
                    }
                }
                .frame(maxWidth: MPSize.minTouchKid * 3)
                .animation(MP.M.gated(MP.M.easeOut), value: step)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Adım \(step + 1) / \(stepLabels.count), \(stepLabels[step])")
            }
            HStack {
                MPCircleButton(systemImage: showsBack ? "chevron.left" : "xmark",
                               accessibilityLabel: showsBack ? "Geri" : "Kapat",
                               action: goBack)
                Spacer(minLength: 0)
            }
        }
        .mpClearsWindowButtons(after: MPSpacing.screenH)
        .padding(.horizontal, MPSpacing.screenH)
        .padding(.top, MPSpacing.sm)
        .padding(.bottom, MPSpacing.md)
    }

    private var showsBack: Bool {
        switch phase {
        case .topic, .companion: return true
        default: return false
        }
    }

    /// Konu adımı bu modda var mı: noktalar ve "Geri" buna göre.
    private var hasTopicStep: Bool { !topicChoices.isEmpty }

    private var stepLabels: [String] {
        StoryCreationSteps.stepLabels(hasTopicStep: hasTopicStep)
    }

    /// Nokta sırası etiket listesinden türetiliyor, elle sayılmıyor: iki yerde
    /// ayrı ayrı sayılsaydı bir adım eklendiğinde biri güncellenir öbürü
    /// unutulur ve "Adım 2 / 4" yanlış yazardı.
    private var stepIndex: Int? {
        switch phase {
        case .mode:      return stepLabels.firstIndex(of: "Masal")
        case .topic:     return stepLabels.firstIndex(of: "Konu")
        case .companion: return stepLabels.count - 1
        default:         return nil
        }
    }

    private func goBack() {
        switch phase {
        case .mode where familyFromFriendStep:
            // "Kim gelsin?"e döner; seçilen kişi bırakılır.
            backToFriends()
        case .topic where familyFromFriendStep && worldPreset != nil:
            backToFriends()
        case .topic where familyFromFriendStep:
            chosenMode = nil
            chosenTopicID = nil
            phase = .mode
        case .little:
            MPSpeech.shared.stop()
            apply(littlePath.back())
        case .littleTopic:
            phase = .little
        case .companion where hasTopicStep && strategy == .direct:
            chosenCompanionID = nil
            chosenTopicID = nil
            phase = .topic
        case .companion, .topic:
            chosenCompanionID = nil
            resetToModes()
        default:
            dismiss()
        }
    }

    private func backToFriends() {
        familyFromFriendStep = false
        chosenFamilyID = nil
        chosenMode = nil
        chosenTopicID = nil
        phase = .little
    }

    private func resetToModes() {
        chosenMode = nil
        chosenTopicID = nil
        strategy = .direct
        phase = .mode
    }

    // MARK: - Phases

    @ViewBuilder
    private var content: some View {
        switch phase {
        case .child:
            StoryChildStep(profiles: profiles, authoredBands: authoredBands,
                           selectedID: $chosenProfileID) {
                phase = supportsChosenChild ? .mode : .unsupportedAge
                enterWorldIfPossible()
            }
        case .unsupportedAge:
            StoryUnsupportedAgeStep(
                childName: profile?.name ?? "",
                childAge: age,
                authoredBands: authoredBands,
                alternatives: supportedAlternatives,
                onPickAnother: { phase = .child },
                onClose: { dismiss() })
        case .mode where level == .little:
            LittleModeStep(
                modes: littleStepModes,
                emphasized: StoryCreationSteps.emphasizedMode(littleStepModes,
                                                              isBedtime: MPBedtime.isBedtime(settings: MPSettingsStore.shared)),
                profiles: profiles,
                authoredBands: authoredBands,
                selectedProfileID: $chosenProfileID,
                onChoose: chooseMode
            )
        case .mode:
            StoryModeStep(
                modes: allowedModes,
                emphasized: StoryCreationSteps.emphasizedMode(allowedModes,
                                                              isBedtime: MPBedtime.isBedtime(settings: MPSettingsStore.shared)),
                childName: profile?.name ?? "",
                profiles: profiles,
                authoredBands: authoredBands,
                selectedProfileID: $chosenProfileID,
                onChoose: chooseMode,
                onSurprise: surprise
            )
        case .topic:
            if let mode = chosenMode {
                TopicStep(mode: mode, topics: topicChoices, lockedTopicIDs: lockedTopicIDs) { topicID in
                    chosenTopicID = topicID
                    phase = .companion
                }
            }
        case .companion where level == .little:
            LittleCompanionStep(
                mode: chosenMode, age: age, topicID: chosenTopicID, source: source,
                familyCharacters: openFamilyCharacters,
                availableRelations: familyRelations
            ) { companionID, familyID in
                chosenCompanionID = companionID
                // Aile karosu seçilmediyse 14'ten gelen ön seçim yerinde kalır.
                if let familyID { chosenFamilyID = familyID }
                begin()
            }
        case .companion:
            CompanionStep(
                ideaID: nil, mode: chosenMode, age: age, topicID: chosenTopicID,
                childName: profile?.name ?? "",
                childColor: profile?.mpColor, source: source,
                familyCharacters: openFamilyCharacters,
                availableRelations: familyRelations,
                selectedFamilyID: $chosenFamilyID,
                // Free text is a parent's surface: in child mode the child
                // picks from the characters the parent made, and cannot type.
                // Masal ailem: ücretsizde bir kişi, fazlası abonelikle (20 Kasım 2026).
                onAddFamily: app.router.isParentMode
                    && app.isUnlocked(.familyCast, usage: .adding(existing: familyCharacters.count))
                    ? { showsFamilyEditor = true } : nil,
                occasions: occasionChoices,
                selectedOccasion: $chosenOccasion,
                onChangeMode: { goBack() }
            ) { companionID in
                chosenCompanionID = companionID
                begin()
            }
        case .little, .littleTopic:
            // Tepe dünyası çizer (`world`).
            EmptyView()
        case .preparing:
            StoryPreparationView(
                childName: profile?.name ?? "",
                modeTitle: chosenMode?.title,
                story: preparedStory,
                facts: preparationFacts,
                onRead: { if let story = preparedStory { phase = .reading(story) } },
                companionID: chosenCompanionID,
                opening: opening
            )

        case .reading(let story):
            // Yeni yapılmış masal her zaman ilk sayfadan açılır.
            StoryReaderView(story: story, startingPage: 0)
                .environmentObject(app)
                .transition(.opacity)
        case .failed:
            StoryCreationFailureView(
                // "Tekrar dene" yine arkadaştan başlatır.
                onRetry: {
                    resetToModes()
                    if familyFromFriendStep { familyFromFriendStep = false; chosenFamilyID = nil }
                    enterWorldIfPossible()
                },
                onClose: { dismiss() },
                reason: failureReason ?? .general
            )
        }
    }

    // MARK: - Tepe dünyası: önce arkadaş

    /// Tepe dünyasının hangi sorusundayız; `nil` ise akış başka bir ekranda.
    /// Üç soru tek görünümdür: aralarında sayfa değişmez, tepe döner.
    private var worldStage: CreationStage? {
        switch phase {
        case .little:      return littlePath.step == .friend ? .friend : .mode
        case .littleTopic: return .topic
        // Kişi "Kim gelsin?"te seçildi: tür ve konu aynı dünyada sorulur.
        case .mode where familyFromFriendStep:  return .mode
        case .topic where familyFromFriendStep: return .topic
        default: return nil
        }
    }

    private func world(_ stage: CreationStage) -> some View {
        let modes = familyFromFriendStep ? littleStepModes : littleModes
        let isBedtime = MPBedtime.isBedtime(settings: MPSettingsStore.shared)
        let emphasized = StoryCreationSteps.emphasizedMode(modes, isBedtime: isBedtime)
        let seats = CreationSeat.seats(friends: worldFriends, family: littleFamily)
        return CreationWorldView(
            stage: stage,
            seats: seats,
            startSeat: seats.firstIndex { $0.id == presetFriendID || $0.id == presetFamilyID?.uuidString } ?? 0,
            newFriendIDs: littleNewFriendIDs,
            childName: profile?.name ?? "",
            modes: StoryCreationSteps.shownModes(modes, emphasized: emphasized),
            emphasized: emphasized,
            readAllModes: familyFromFriendStep ? [] : littleReadAllModes,
            presetMode: worldPreset,
            topicMode: chosenMode,
            topics: phase == .littleTopic ? littleTopics : topicChoices,
            lockedTopicIDs: lockedTopicIDs,
            profiles: profiles,
            authoredBands: authoredBands,
            selectedProfileID: $chosenProfileID,
            stepLabel: worldStepLabel(stage),
            isBedtime: isBedtime,
            // Okuyan çocuk ve ebeveyn soruyu kendi okur; hoparlör yine çalar.
            speaksItself: level == .little,
            note: freeStoryNote,
            onFriend: { seat in
                switch seat {
                case .friend(let friend): chooseFriend(friend.id)
                case .family(let character): chooseFamilyFirst(character.id)
                case .surprise: chooseFriend(nil)
                }
            },
            asksTopic: asksTopic(after:),
            onMode: { mode in
                if familyFromFriendStep { chooseMode(mode) } else { apply(littlePath.chooseMode(mode)) }
            },
            onTopic: { topicID in
                // Özel gün de bir karo; konu değil, kendi masalı var.
                chosenOccasion = topicID.flatMap(SpecialDayKind.init(occasionID:))
                chosenTopicID = chosenOccasion == nil ? topicID : nil
                begin()
            },
            onSurprise: level == .big ? surpriseFromWorld : nil,
            onOpening: { opening = $0 },
            onBack: goBack
        )
        // Çocuk değişince dünya baştan kurulur: arkadaşlar da değişebilir.
        .id(chosenProfileID)
        .transition(.opacity)
    }

    /// Üst çubuğun sözü: "Adım 2 / 3, Masal". Konu ancak tür seçilince belli olur.
    private func worldStepLabel(_ stage: CreationStage) -> String {
        let labels = littlePath.labels + (stage == .topic ? ["Konu"] : [])
        let index = min(stage.rawValue, labels.count - 1)
        return "Adım \(index + 1) / \(labels.count), \(labels[index])"
    }

    private var lockedTopicIDs: Set<String> {
        app.isUnlocked(.premiumWorlds) ? [] : Capability.lockedTopicIDs
    }

    /// "Kim gelsin?"te gösterilen Masal ailem kişileri: açık olanlardan, en az
    /// bir modun (ana sayfada seçildiyse o modun) taşıyabildikleri.
    /// Masal ailem sayfasında seçilen kişi hep vardır ve öndedir.
    private var littleFamily: [FamilyCharacter] {
        let chosen = familyCharacters.filter { $0.id == presetFamilyID }
        return (chosen + openFamilyCharacters.filter { $0.id != presetFamilyID }).filter { character in
            let modes = modes(carrying: character)
            return worldPreset.map(modes.contains) ?? !modes.isEmpty
        }
    }

    /// Ana sayfada seçilen tür, bu çocuğa yazılabiliyorsa.
    private var worldPreset: StoryMode? { preset.flatMap { allowedModes.contains($0) ? $0 : nil } }

    /// Bu kişiyi masala alabilen modlar.
    private func modes(carrying character: FamilyCharacter) -> [StoryMode] {
        allowedModes.filter { source.availableFamilyRelations(mode: $0, age: age).contains(character.relation.kind) }
    }

    /// Okul öncesi mod adımının modları: Masal ailem'den biri seçildiyse onu taşıyabilenler.
    private var littleStepModes: [StoryMode] {
        guard familyFromFriendStep,
              let character = familyCharacters.first(where: { $0.id == chosenFamilyID }) else { return allowedModes }
        let modes = modes(carrying: character)
        return modes.isEmpty ? allowedModes : modes
    }

    private func chooseFriend(_ id: String?) {
        // Masal ailem sayfasından biriyle gelindi ama başka arkadaş seçildi.
        chosenFamilyID = nil
        apply(littlePath.chooseFriend(id))
    }

    private func chooseFamilyFirst(_ id: UUID) {
        MPSpeech.shared.stop()
        chosenFamilyID = id
        chosenCompanionID = nil
        familyFromFriendStep = true
        if let worldPreset { chooseMode(worldPreset) } else { phase = .mode }
    }

    /// Bu çocuğun beşliden hiç masal almadığı arkadaşlar (27 Kasım 2026).
    /// Hiç P56 masalı olmayan çocukta rozet yok: herkes yeni, rozet bir şey söylemez.
    private var littleNewFriendIDs: Set<String> {
        guard let profile else { return [] }
        let met = P56RecentBooks.metCompanionIDs(forChild: profile.id, in: storyManager.stories)
        guard !met.isEmpty else { return [] }
        return Set(worldFriends.map(\.id)).subtracting(met)
    }

    /// Seçilen arkadaşla her kitabı bu çocuğa verilmiş modlar.
    private var littleReadAllModes: Set<StoryMode> {
        guard let profile, littlePath.step != .friend else { return [] }
        let recent = P56RecentBooks.ids(forChild: profile.id, in: storyManager.stories)
        guard !recent.isEmpty else { return [] }
        return Set(littleModes.filter { mode in
            P56RecentBooks.hasReadAll(source.pilotBookIDs(mode: mode, companionID: littlePath.companionID, age: age),
                                      recent: recent)
        })
    }

    /// Bu arkadaşla yazılabilen modlar; boşsa (olmaması gerekir) bandın modları.
    private var littleModes: [StoryMode] {
        let modes = source.worldModes(forCompanionID: littlePath.companionID, age: age)
            .filter(allowedModes.contains)
        return modes.isEmpty ? allowedModes : modes
    }

    /// Yolun her dokunuşu buradan geçer: adım değişir, masal yalnızca `.begin`'de yazılır.
    private func apply(_ outcome: StoryCreationSteps.LittlePath.Outcome) {
        switch outcome {
        case .close:
            dismiss()
        case .show:
            break
        case .begin:
            guard let mode = littlePath.mode else { return }
            MPSpeech.shared.stop()
            chosenMode = mode
            strategy = .direct
            chosenTopicID = nil
            chosenCompanionID = littlePath.companionID
            chosenOccasion = nil
            refreshFamilyRelations()
            worldOccasions = writableOccasions(mode: mode, companionID: chosenCompanionID)
            if littleTopics.isEmpty { begin() } else { phase = .littleTopic }
        }
    }

    /// Bu yolun konuları, önce özel günler. `topicChoices` yalnızca büyük yolun
    /// `chooseMode`'unda dolar; burada okunursa boş ya da önceki modun
    /// listesi geliyordu. Konular seçilen moddan şimdi alınır.
    private var littleTopics: [StoryTopicChoice] {
        guard phase == .little || phase == .littleTopic, let mode = chosenMode else { return [] }
        return StoryCreationSteps.worldTopics(
            occasions: worldOccasions,
            topics: source.worldTopicChoices(mode: mode, companionID: littlePath.companionID, age: age))
    }

    /// Bu türden sonra bir soru daha var mı: üst çubuk son soruda dolar.
    private func asksTopic(after mode: StoryMode) -> Bool {
        let friendID = familyFromFriendStep ? nil : littlePath.companionID
        return !source.worldTopicChoices(mode: mode, companionID: friendID, age: age).isEmpty
            || (!familyFromFriendStep && !writableOccasions(mode: mode, companionID: friendID).isEmpty)
    }

    /// Çocuğun etkin günlerinden bu tür ve arkadaşla gerçekten yazılabilenler.
    private func writableOccasions(mode: StoryMode, companionID: String?) -> [SpecialDayKind] {
        Self.occasionChoices(active: profile.map { SpecialDayStore().activeKinds(for: $0.id) } ?? [],
                             writable: source.occasionChoices(forAge: age, mode: mode))
            .filter { source.canWrite(occasionID: $0.occasionID, mode: mode, companionID: companionID, age: age) }
    }

    // MARK: - Choosing

    private var source: any StoryChoiceSource { StoryChoiceSources.current }

    /// The child's age. `MainContentView` never reaches this flow without a
    /// profile; the fallback is the MVP band's age only so previews render.
    private var age: Int { profile?.age ?? AgeBandResolver.mvp.upperBound }

    /// Bu bantta kurulabilen modlar. Uyku saatinde de üçü (15 Ekim 2026);
    /// Uyku öncesi yalnızca öne çıkar.
    private var allowedModes: [StoryMode] { source.availableModes(forAge: age) }

    /// Masal yazılmış bantlar, içerikten. Ekranda bir cümleye dönüşüyor.
    private var authoredBands: [AgeBand] { source.authoredBands() }

    /// Bu masalın çocuğu için masal yazılmış mı.
    ///
    /// Akışın her girişinde sorulur, bir kez değil: ebeveyn çocuk adımında
    /// desteklenmeyen bir kardeşe geçebilir ve o an da aynı cevap gerekir.
    private var supportsChosenChild: Bool {
        StoryCreationSteps.supportsAge(age, authored: authoredBands)
    }

    /// Masal yazılabilecek diğer çocuklar. Açıklama ekranı "başka bir çocuk
    /// seç" teklifini yalnızca bunlar varken yapıyor.
    private var supportedAlternatives: [UserProfile] {
        guard let id = profile?.id else { return [] }
        return StoryCreationSteps.supportedAlternatives(
            to: id, among: profiles, authored: authoredBands)
    }

    private func chooseMode(_ mode: StoryMode) {
        chosenMode = mode
        strategy = .direct
        chosenTopicID = nil
        chosenOccasion = nil
        // `onChange(of: chosenMode)` sonra da tazeler; adım kararı şimdi gerekli.
        topicChoices = source.topicChoices(forAge: age, mode: mode)
        if familyFromFriendStep {
            // Kişi "Kim gelsin?"te seçildi: arkadaş yeniden sorulmaz.
            refreshFamilyRelations()
            if source.worldTopicChoices(mode: mode, companionID: nil, age: age).isEmpty { begin() } else { phase = .topic }
            return
        }
        phase = topicChoices.isEmpty ? .companion : .topic
    }

    /// "Bana sürpriz yap": MagicPaper picks the mode, looking at what this
    /// child read last so the surprise is not a repeat.
    private func surprise() {
        guard let profile else { return dismiss() }
        do {
            let recent = storyManager.recentModes(for: profile)
            let resolved = try source.resolveMode(
                strategy: .surprise,
                requested: nil,
                forAge: age,
                recent: recent
            )
            // Çocuğa göre (1 Aralık): gece uyku masalı, yoksa sonuna kadar okuduğu mod.
            chosenMode = StoryCreationSteps.surpriseMode(
                resolved: resolved, available: allowedModes, recent: recent,
                isBedtime: MPBedtime.isBedtime(settings: MPSettingsStore.shared),
                scores: StoryUsageStore().modeScores(of: storyManager.stories, for: profile.id))
            strategy = .surprise
            // Sürpriz başka soru sormaz: ebeveyn "sen seç" dedi. Konu ve arkadaş
            // boş kalınca motor bütün içerikten seçiyor, sürprizin istediği şey.
            chosenTopicID = nil
            chosenCompanionID = nil
            // Sürpriz özel gün yazmaz: gün ebeveynin ya da çocuğun seçimidir.
            chosenOccasion = nil
            // `chosenMode`'un onChange'i `begin` sonrasına kalır; aile adayı
            // yeni moda göre şimdi süzülmeli.
            refreshFamilyRelations()
            // Sürpriz konu sormaz (yukarıdaki not, CLAUDE.md "Bana sürpriz yap
            // doğrudan yazar"); konu adımı yalnız çocuğun kendi seçtiği yolda.
            begin()
        } catch {
            logger.error("Sürpriz mod seçilemedi: \(storyFailureDetail(error), privacy: .private)")
            failureReason = StoryFailureReason(error)
            phase = .failed
        }
    }

    /// Tepe dünyasındaki "Bana sürpriz yap": yazılıyor ekranı aynı sahneden sürer.
    private func surpriseFromWorld() {
        MPSpeech.shared.stop()
        surprise()
        if phase == .preparing { opening = CreationOpening(actor: .surprise, mode: chosenMode) }
    }

    // MARK: - Building

    /// The chosen Masal ailem character, if this mode can still carry it. A
    /// character chosen and then made unavailable by going back to another
    /// mode is dropped rather than failing the story.
    private var chosenFamily: FamilyCharacter? {
        guard let character = familyCharacters.first(where: { $0.id == chosenFamilyID }) else { return nil }
        return familyRelations.contains(character.relation.kind) ? character : nil
    }

    /// The chosen special day for the engine; a new sibling carries the
    /// sibling the parent picked, if it is still in the child's Masal ailem.
    private var chosenOccasionRequest: OccasionRequest? {
        guard let kind = chosenOccasion, let profile else { return nil }
        let day = SpecialDayStore().days(for: profile.id).first { $0.kind == kind }
        let sibling = day?.siblingID.flatMap { id in familyCharacters.first { $0.id == id } }
        return kind.request(sibling: sibling)
    }

    /// Chips: the child's active days the engine can write in this mode and
    /// age, in the store's order.
    static func occasionChoices(active: [SpecialDayKind], writable: [String]) -> [SpecialDayKind] {
        active.filter { writable.contains($0.occasionID) }
    }

    /// Masal ailem'den yeni masala katılabilecekler (20 Kasım 2026):
    /// ücretsizde ilk kişi, abonelikle hepsi. Diğerleri ve onlarla yazılmış
    /// masallar yerinde kalır, yalnızca yeni masala katılmaz.
    private var openFamilyCharacters: [FamilyCharacter] {
        familyCharacters.enumerated()
            .filter { app.isUnlocked(.familyCast, usage: .using(position: $0.offset)) }
            .map(\.element)
    }

    private func begin() {
        guard preparationTask == nil else { return }
        guard let profile else { return dismiss() }
        preparedStory = nil
        preparationFacts = nil
        phase = .preparing

        preparationTask = Task {
            defer { preparationTask = nil }
            do {
                try await Task.sleep(for: .seconds(StoryPreparationScript.composeDelay))
                let story = try await storyManager.createStory(
                    for: profile,
                    mode: chosenMode,
                    strategy: strategy,
                    storyIdeaID: nil,
                    companionID: chosenCompanionID,
                    subOption: chosenTopicID,
                    family: chosenFamily,
                    occasion: chosenOccasionRequest,
                    awaitsFirstOpening: true
                )
                // E7: the story is in the library, so the free day closes (or a
                // trial star is spent). A subscriber spends nothing.
                LiveEntitlementService.shared.consume(.unlimitedTextStories)
                // Composition takes milliseconds; the preparation screen plays
                // the masal atölyesi and offers "Masalı oku" at the cover.
                preparationFacts = .gather(story: story, profile: profile, family: chosenFamily,
                                           isFirstRun: false)
                preparedStory = story
            } catch is CancellationError {
                return
            } catch {
                // §29: the detail goes to the log, never to the parent.
                logger.error("Masal yazılamadı: \(storyFailureDetail(error), privacy: .private)")
                failureReason = StoryFailureReason(error)
                phase = .failed
            }
        }
    }
}
