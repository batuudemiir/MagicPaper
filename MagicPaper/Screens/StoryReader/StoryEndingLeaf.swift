import SwiftUI

/// Masal sonu: son sayfa kitaba çekilir, kitap kapanır, kahraman üstüne çıkar.
///
/// 23 Aralık 2026 (Batuhan, "tepe dünyası"; `docs/HAREKET_SETI.md`): masal yazma
/// adımlarının dönüşü. Son sayfa çevrilmez; bu yaprak onu aynen devralır
/// (`takesOverPage`). Sıra gündüz: kitap kapanır → en çok bir büyük an (seri,
/// ellinci masal, yıldız katı ya da rozet) → kazanılanlar kitaptan çıkıp
/// yerlerine konar, kahraman soruyu sorar → "Ana sayfaya dön"de kitap Kitaplık
/// simgesine uçar. Kahraman masalın kaydından gelir, son sayfanın resminden değil.
///
/// Uyku vaktinde sessiz: sayfa kitaba süzülür, kahraman içinde uyur, sayfa
/// yorgan olur. Ses, titreşim ve soru yok; "İyi geceler" ekranı karartıp kapatır.
///
/// Dokunmak sahneyi sona atlatır. Hareketi Azalt'ta her sahnenin son karesi belirir.
/// Her masalın sonunda o masala bağlı kısa bir oyun var (25 Aralık 2026, Batuhan):
/// gündüz "Sıra sende" kartıyla açılır, uyku vaktinde yorganı çocuk örter. İkisi de
/// isteğe bağlı; ana sayfaya dönüş ve "İyi geceler" oyunu beklemez.
///
/// "Bir masal daha" ve okuma süresi burada yok (24 Kasım 2026).
struct StoryEndingLeaf: View {

    let story: Story
    let theme: MP.ReadTheme
    let accent: Color
    /// Okuyucu sonraki yaprağı önceden çizebilir; sahne yaprak gerçekten açılınca başlar.
    let isCurrent: Bool
    /// Masalın kendi oyunu; yoksa çeşit havuzundan gelir.
    var ownGame: StoryGame?
    /// Stüdyoda denenen oyun: seçilmez, geçmişe yazılmaz.
    var studioGame: StoryGame?
    /// Artınca açık oyun kapanır.
    var gameClosings = 0
    /// Okuyucunun son sayfası, olduğu gibi; buradan çekilir.
    var lastPage: StoryPageView?
    var readerSafeTop: CGFloat = 0
    let onClose: () -> Void
    var onGoodNight: () -> Void = {}
    var onGame: (GameEvent) -> Void = { _ in }

    @EnvironmentObject private var app: MPAppState
    @StateObject private var player = EndingPlayer(.closing)
    @StateObject private var streak = MPStreak.shared
    @StateObject private var news = MPBadgeNews.shared
    @StateObject private var settings = MPSettingsStore.shared
    @Environment(\.locale) private var interfaceLocale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var verticalClass

    @State private var began = false
    /// Uyku yaprağı mı: sahne başlayınca kesinleşir, ortasında değişmez.
    @State private var night: Bool?
    @State private var moment: EndingBigMoment?
    /// Bu masalın ödülleri; görüldü diye işaretlenince de yaprakta kalır.
    @State private var badges: [MPBadge] = []
    @State private var levels: [MPStarLevel] = []
    @State private var tiles: [Earned] = []
    @State private var leaving = false
    /// Okuyucu kapandı: bekleyen dönüş sahnesi artık oynamaz.
    @State private var closed = false
    @State private var fadingToNight = false
    /// Kahramana dokununca kendi hareketini oynar.
    @State private var heroMove = 0
    /// Bu masalın oyunu; sahne başlayınca kesinleşir. Anahtar kapalıysa `nil`.
    @State private var game: StoryGame?
    @State private var gameSeed = 0
    /// Masalı okuyan çocuk ve yaşı: oyunun geçmişi ve zorluğu ona göre.
    @State private var reader: UUID?
    @State private var gameAge: Int?
    @State private var playing = false
    /// Oyun yerine oturdu ve kazanılanları bütünüyle örttü.
    @State private var gameCovers = false
    /// Masalın resimleri ve kelimeleri.
    @State private var tale = StoryGameTale()
    @State private var nightGame = NightGame()
    @State private var stars = StarsGame()
    @State private var cover = EndingCover()

    private var moves: Bool { !reduceMotion && !holdsStill }
    private var cast: EndingCast { EndingCast(story: story) }

    var body: some View {
        ZStack {
            // Oyun bütünüyle örtünce kurulu kalmaz: `accessibilityHidden` ve `opacity` düğmelerini
            // VoiceOver'dan çıkarmaya yetmedi. Durumu `player`da; dönünce son karesiyle gelir.
            if !gameCovers {
                EndingShow(player: player, cast: cast, page: lastPage, theme: theme, readerSafeTop: readerSafeTop,
                           night: isNight, top: isNight && hasNightExtras ? 0.46 : EndingGeometry.usualTop, move: heroMove,
                           cover: game == .blanket ? cover : nil) { geometry, safe in
                    panel(geometry, safe)
                }
                .transition(.identity)
            }
            gameLayer
            if fadingToNight {
                MP.C.introNight.ignoresSafeArea()
                    .transition(.opacity)
                    .accessibilityHidden(true)
            }
        }
        // Boş bir yere dokunmak sayfa çevirmesin; sahneyi sona atlatır.
        .contentShape(Rectangle())
        .onTapGesture(perform: tapped)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Masal bitti")
        .task(id: isCurrent) { await begin() }
        .task(id: playing) {
            guard playing else { return }
            try? await Task.sleep(for: .seconds(MP.M.StoryGameBeat.cover))
            if !Task.isCancelled, playing { gameCovers = true }
        }
        .onChange(of: gameClosings) { _, _ in leaveGame() }
        .onChange(of: isCurrent) { _, current in if !current { leaveGame() } }
        .onDisappear { player.stop(); closed = true }
    }

    // MARK: - Oyun

    /// Gündüz oyunu kazanılanların üstünde açılır; alttaki sahne yerinde durur.
    private var gameLayer: some View {
        GeometryReader { proxy in
            ZStack {
                if playing, let game {
                    StoryGameView(game: game, cast: cast, seed: gameSeed, settingID: story.origin?.settingID, age: gameAge, tale: tale,
                                  readerSafeTop: readerSafeTop,
                                  homeTitle: app.readerInOnboarding ? StoryEndingCopy.onboardingNext : "Ana sayfaya dön",
                                  homeIcon: app.readerInOnboarding ? "arrow.right" : "house",
                                  onFinish: { onGame(.finished) }, onHome: leaveForHome)
                        .transition(.hillRoll(top: proxy.size.height * 0.45, geometry: HillGeometry(size: proxy.size),
                                              reduceMotion: !moves))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }

    private var gamesOn: Bool { settings.storyGames && MPRemoteFlags.value(.storyGames, default: true) }

    private func chooseGame(night: Bool) {
        guard gamesOn else { return }
        let profiles = ProfileManager.shared
        reader = story.childProfileID ?? profiles.currentProfile?.id
        gameAge = profiles.profiles.first { $0.id == reader }?.age
        tale = studioGame == nil
            ? StoryGameTale(story: story, spells: story.language == .turkish && interfaceLocale.language.languageCode == .turkish) : .studio
        game = studioGame ?? pickedGame(night: night)
        gameSeed = story.childProfileID.flatMap { StoryUsageStore().stats(of: story.id, for: $0)?.completions } ?? 0
    }

    private func pickedGame(night: Bool) -> StoryGame {
        let store = StoryGameHistoryStore()
        let history = reader.map(store.history) ?? StoryGameHistory()
        let picked = night ? StoryGame.night(history: history)
            : StoryGame.day(own: ownGame, keepsOwn: StoryGame.isFriendsBook(story.origin?.blueprintID),
                            pool: StoryGame.pool(age: gameAge, pictures: tale.pictures.count, hasWord: !tale.words.isEmpty),
                            story: story.id, history: history)
        if let reader { store.record(picked, story: story.id, for: reader) }
        return picked
    }

    private func play() {
        guard !playing, !leaving, isCurrent else { return }
        onGame(.started)
        MPSound.play(.page)
        withAnimation(moves ? MP.M.Hill.roll : MP.M.slow) { playing = true }
    }

    private func leaveGame() {
        guard playing else { return }
        gameCovers = false
        withAnimation(moves ? MP.M.easeOut : MP.M.base) { playing = false }
        onGame(.left)
    }

    private func leaveForHome() {
        if app.readerInOnboarding { return onClose() }
        gameCovers = false
        withAnimation(MP.M.easeOut) { playing = false }
        goHome()
    }

    @ViewBuilder
    private func panel(_ geometry: EndingGeometry, _ safe: EdgeInsets) -> some View {
        switch player.scene {
        case .closing: if isNight { EmptyView() } else { closingPanel(geometry, safe) }
        case .placing(let badge, _, _):
            EndingBigPanel(title: badge.family.grownTitle, detail: nil, geometry: geometry, safe: safe, step: player.step, onContinue: earn)
        case .badge, .series, .fiftieth, .level:
            if let moment {
                EndingBigPanel(title: moment.title(interfaceLocale),
                               detail: moment.detail(interfaceLocale, childName: story.childName),
                               others: moment.others, geometry: geometry, safe: safe, step: player.step,
                               button: sewn?.family.putTitle ?? "Devam", onContinue: { if let sewn { put(sewn) } else { earn() } })
            }
        case .earned, .home: earnedPanel(geometry, safe)
        case .night: nightPanel(geometry, safe)
        case .timeUp: EmptyView()
        }
    }

    // MARK: - Sıra

    /// Uyku saati ya da karanlık kâğıtta okunan uyku masalı: ikisinde de sessiz son.
    private var isBedtime: Bool {
        MPBedtime.isBedtime(settings: settings) || (story.origin?.mode == .bedtime && theme.isDark)
    }

    private var isNight: Bool { night ?? isBedtime }

    private func begin() async {
        guard isCurrent else { return }
        // Yaprağa geri dönüldü: yarıda kalan sahne beklemez, sona geçer.
        if began { return player.skip() }
        began = true
        let night = isBedtime
        self.night = night
        chooseGame(night: night)
        // Uyuyan çizim sahneden önce açılır; sayfa bu arada durur.
        if night, let friend = cast.hero.friend { await EndingSleeper.load(friend) }
        // Sayfa bir an durur: okur son cümleyi görür, ödüller de bu arada yazılır.
        let hold = night ? MP.M.EndingNightBeat.hold : MP.M.EndingCloseBeat.hold
        try? await Task.sleep(for: .seconds(moves ? hold : 0.05))
        if Task.isCancelled { began = false; return }
        if night { sleep() } else { close() }
    }

    private func close() {
        let beat = MP.M.EndingCloseBeat.self
        player.play(.closing, rolls: false, pulls: true, animated: moves, cues: [
            .init(at: 0) { MPSound.play(.page) },
            .init(at: beat.shut, always: true) { MPHaptics.storyEnding(); MPSound.play(.ending) },
            .init(at: beat.title, step: 1),
            .init(at: beat.detail, step: 2)
        ], still: 2, then: afterClosing)
    }

    /// Kitap kapandı: varsa tek büyük an, yoksa doğrudan kazanılanlar.
    private func afterClosing() {
        takeAwards()
        if let milestone = MPMilestone.reached(by: story, stories: StoryGenerationManager.shared.stories) {
            moment = .milestone(milestone)
        } else if !badges.isEmpty || !levels.isEmpty {
            moment = .awards(badges: badges, level: levels.last)
        }
        guard let moment, let scene = moment.scene else { return earn() }
        player.play(scene, rolls: true, animated: moves, cues: moment.cues)
    }

    /// Az önce dikilen rozet; öbür büyük anlarda nil.
    private var sewn: MPBadge? {
        if case .badge(let badge) = player.scene { return badge }
        return nil
    }

    /// Rozet kendi yerine uçar; aynı büyük anın ikinci yarısı.
    private func put(_ badge: MPBadge) {
        let stored = story.childProfileID.flatMap { MPBadgeStore().storedLedger(for: $0) }
        player.play(EndingBigMoment.placing(badge, earned: stored?.earnedIDs ?? []), rolls: true, animated: moves,
                    cues: EndingBigMoment.placingCues)
    }

    private func earn() {
        if case .earned = player.scene { return }
        tiles = earned
        let count = tiles.count, landed = EndingMotion.allLanded(count), beat = MP.M.EndingEarnedBeat.self
        var cues: [EndingPlayer.Cue] = [.init(at: 0.05) { MPSound.play(.page) }, .init(at: beat.bravo, step: 1)]
        for i in 0..<count {
            cues.append(.init(at: EndingMotion.lands(i), step: 2 + i) { MPHaptics.selection(); MPSound.play(.earned) })
        }
        cues += [.init(at: landed + beat.question, step: count + 2),
                 .init(at: landed + beat.fact, step: count + 3),
                 .init(at: landed + beat.button, step: count + 4)]
        player.play(.earned(count), rolls: true, animated: moves, cues: cues)
    }

    private func sleep() {
        takeAwards()
        let beat = MP.M.EndingNightBeat.self
        player.play(.night, rolls: false, pulls: true, animated: moves, cues: [
            .init(at: beat.title, step: 1), .init(at: beat.detail, step: 2),
            .init(at: beat.extras, step: 3), .init(at: beat.button, step: 4)
        ])
    }

    private func takeAwards() {
        badges = news.fresh
        levels = news.freshStarLevels
        guard let child = story.childProfileID, !badges.isEmpty || !levels.isEmpty else { return }
        MPBadgeStore().markSeen(badges.map(\.id) + levels.map(\.id), for: child)
    }

    private func tapped() {
        guard began, !leaving, !playing else { return }
        switch player.scene {
        case .badge(let badge):
            if player.settled { put(badge) } else { player.skip() }
        case .placing, .series, .fiftieth, .level:
            if player.settled { earn() } else { player.skip() }
        case .earned:
            if player.settled { heroMove += 1 } else { player.skip() }
        default: player.skip()
        }
    }

    /// Kahraman kitaba atlar, okuyucu kapanır; kitabın uçuşu ana sayfanın üstünde sürer.
    private func goHome() {
        guard !leaving else { return }
        guard moves, !voiceOver else {
            app.router.tab = .home
            onClose()
            return
        }
        let turn = player.turn
        // Dokunuş hemen görünür: yazılar çekilir. Ana sayfa ondan sonra, duran sahnenin
        // altında kurulur; sahnenin saati ilk kareyi bekler, iş atlayışla uçuşun arasına düşmez.
        withAnimation(MP.M.easeOut) { leaving = true }
        Task {
            try? await Task.sleep(for: .seconds(MP.M.EndingHomeBeat.clear))
            guard !closed else { return }
            app.router.tab = .home
            jumpIntoBook(turn: turn)
        }
    }

    private func jumpIntoBook(turn: Double) {
        player.play(.home, rolls: false, base: turn, cues: [.init(at: MP.M.EndingHomeBeat.inside) { MPSound.play(.page) }]) {
            app.endingFlight = EndingFlight(cast: cast, turn: turn, large: typeSize.isAccessibilitySize)
            var still = Transaction()
            still.disablesAnimations = true
            withTransaction(still) { onClose() }
        }
    }

    /// Ekran kararır, sonra okuyucu kapanır. Hareketi Azalt'ta da aynı çapraz geçiş.
    private func sayGoodNight() {
        withAnimation(MP.M.page) { fadingToNight = true }
        Task {
            try? await Task.sleep(for: .seconds(MP.M.RagiBeat.nightFade))
            if !closed { onGoodNight() }
        }
    }

    // MARK: - Kitap kapandı

    private func closingPanel(_ geometry: EndingGeometry, _ safe: EdgeInsets) -> some View {
        EndingPanel(top: geometry.highTop, safe: safe) {
            EndingTitle(text: MPAppLanguage.interfaceText("Masal bitti!", locale: interfaceLocale), shown: player.step >= 1)
            Text("\(story.title) masalını bitirdin.")
                .mpText(.body).foregroundStyle(MP.ReadTheme.cream.muted)
                .multilineTextAlignment(.center)
                .opacity(player.step >= 2 ? 1 : 0)
        } action: { EmptyView() }
    }

    // MARK: - Kazanılanlar

    fileprivate struct Earned: Identifiable {
        let id: String, icon: String, tone: MPWorldTone, value: String, label: String
    }

    /// Masal okuyucu açılmadan önce bitmemişse yıldız yenidir (karar 13 Ekim:
    /// her biten masal bir yıldız). Tekrar okumada yıldız sözü verilmez.
    /// Rozetin büyük anı oynadıysa burada ikinci kez çıkmaz (9 Aralık incelemesi).
    private var earned: [Earned] {
        let others = StoryGenerationManager.shared.stories.filter {
            $0.id != story.id && $0.childProfileID == story.childProfileID
        }
        let words = MPVocabulary.newWordCount(in: story, comparedTo: others)
        var hadAwardMoment = false
        if case .awards = moment { hadAwardMoment = true }
        let badge = hadAwardMoment ? nil : badges.first
        return StoryEndingEarned.ids(isFinished: story.isFinished, hasBadge: badge != nil, newWords: words)
            .compactMap { id -> Earned? in
                switch id {
                case "sticker":
                    return .init(id: id, icon: "star", tone: .lav, value: "Çıkartma", label: "albümüne eklendi")
                case "badge":
                    guard let badge else { return nil }
                    return .init(id: id, icon: badge.icon, tone: badge.tone, value: badge.title, label: "yeni rozet")
                case "star":
                    return .init(id: id, icon: "star.fill", tone: .yellow, value: "+1", label: "yıldız")
                case "words":
                    return .init(id: id, icon: "book.closed", tone: .sky, value: "\(words)", label: "yeni kelime")
                default:
                    return nil
                }
            }
    }

    private var question: String? {
        guard settings.talkPrompts else { return nil }
        return StoryTalkPrompts.questions(for: story).first
    }

    private func earnedPanel(_ geometry: EndingGeometry, _ safe: EdgeInsets) -> some View {
        let after = tiles.count + 2
        // Balon tepenin üstüne en büyük yazı boylarında sığmaz; soru o zaman altta.
        let inBubble = !typeSize.isAccessibilitySize
        let asks = question != nil && player.step >= after
        return ZStack(alignment: .topLeading) {
            EndingPanel(top: geometry.earnedTop, safe: safe) {
                if !tiles.isEmpty { tileRow }
                if let question, !inBubble {
                    talkLine(question).opacity(asks ? 1 : 0)
                }
                VStack(spacing: MPSpacing.lg) {
                    // Masalın tek gerçek bilgisi, yalnızca gündüz.
                    if let fact = story.fact { factLeaf(fact) }
                    if StoryColophon.hasDedication(story) { closingAndColophon(.cream) }
                    SeriesEndingSection(story: story, theme: .cream, accent: MP.C.introPurple)
                }
                .opacity(player.step >= after + 1 ? 1 : 0)
            } action: {
                // Yatayda yan yana: kazanılanlara yer kalsın.
                let row = verticalClass == .compact ? AnyLayout(HStackLayout(spacing: MPSpacing.md))
                    : AnyLayout(VStackLayout(spacing: MPSpacing.md))
                row {
                    if let game { StoryGameCard(game: game, action: play) }
                    if app.readerInOnboarding {
                        MPButton(title: StoryEndingCopy.onboardingNext, systemImage: "arrow.right", size: .hero,
                                 fullWidth: true, action: onClose)
                    } else {
                        MPButton(title: "Ana sayfaya dön", systemImage: "house", size: .hero, fullWidth: true, action: goHome)
                    }
                }
                // Kart ve düğme birlikte sığsın; daha büyüğünde sözcükler kesiliyordu.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .opacity(player.step >= after + 2 ? 1 : 0)
                .offset(y: player.step >= after + 2 ? 0 : MP.S.x5)
                .disabled(player.step < after + 2)
            }
            speech(geometry, safe, asks: asks && inBubble)
        }
        .overlayPreferenceValue(EarnedSpots.self) { spots in
            GeometryReader { proxy in
                EarnedFliers(player: player, tiles: tiles, spots: spots.mapValues { proxy[$0] }, geometry: geometry) { art($0) }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        // Eve dönerken yazılar çekilir, sahne kalır.
        .opacity(leaving ? 0 : 1)
    }

    /// Kahramanın üstü: önce "Bravo", sonra balonda sorusu.
    private func speech(_ geometry: EndingGeometry, _ safe: EdgeInsets, asks: Bool) -> some View {
        let heroX = geometry.point(EndingMotion.earnedHero, top: 0).x
        let head = geometry.earnedTop - CGFloat(cast.hero.height * 0.86 + 8) * geometry.unit
        // Yatayda balon sol üstteki kapat düğmesinin yanından başlar.
        let edge = StoryPageView.gutter + (verticalClass == .compact ? MP.S.tapMin + MPSpacing.md : 0)
        // Geniş ekranda kahraman ortadadır: balon kenarda kalmaz, onun yanına gelir.
        let lead = max(edge, heroX - 130)
        return ZStack(alignment: .bottomLeading) {
            if asks, let question {
                WorldBubble(text: question, tail: max(MP.S.x6, heroX - lead), animated: moves)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Birlikte konuşalım: \(question)")
            } else {
                EndingTitle(text: StoryEndingCopy.bravo(story.childName, locale: interfaceLocale), shown: player.step >= 1)
                    .transition(.opacity)
            }
        }
        .padding(.leading, lead)
        .padding(.trailing, StoryPageView.gutter)
        .frame(width: geometry.size.width, height: max(0, head), alignment: .bottomLeading)
    }

    private var tileRow: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: MPSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .top, spacing: MPSpacing.sm))
        return layout {
            ForEach(Array(tiles.enumerated()), id: \.element.id) { index, item in
                tile(item, shown: player.step >= index + 2)
            }
        }
        // Dört karo da tek satıra sığsın.
        .fixedSize(horizontal: false, vertical: true)
    }

    private func tile(_ item: Earned, shown: Bool) -> some View {
        VStack(spacing: MP.S.x1) {
            art(item)
                .frame(width: MPSize.minTouchHero, height: MPSize.minTouchHero)
                .anchorPreference(key: EarnedSpots.self, value: .center) { [item.id: $0] }
                .opacity(shown ? 1 : 0)
                .accessibilityHidden(true)
            VStack(spacing: 0) {
                Text(item.value).mpText(.cardTitle).foregroundStyle(MP.C.introInk)
                    .lineLimit(2).minimumScaleFactor(0.7)
                Text(item.label).mpText(.footnote).foregroundStyle(MP.ReadTheme.cream.muted)
                    .minimumScaleFactor(0.8)
            }
            .multilineTextAlignment(.center)
            .opacity(shown ? 1 : 0)
        }
        .padding(.vertical, MPSpacing.sm)
        .padding(.horizontal, MPSpacing.xs)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Konana kadar boş yuva; konunca kâğıt karo.
        .background {
            RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous).fill(MP.C.World.ground)
                .offset(y: shown ? MP.E.width : 0)
            RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous)
                .fill(MP.C.introPaper).opacity(shown ? 1 : 0)
        }
        .scaleEffect(shown || !moves ? 1 : 0.94)
        .animation(moves ? MP.M.Hill.jelly : MP.M.base, value: shown)
        .accessibilityElement(children: .combine)
        .accessibilityHidden(!shown)
    }

    @ViewBuilder
    private func art(_ item: Earned) -> some View {
        switch item.id {
        case "sticker":
            StickerView(sticker: MPSticker(id: story.id.uuidString, title: story.title,
                                           art: LibraryShelfModel.coverArt(story), date: Date(),
                                           place: story.origin?.settingID), size: 52)
        case "star":
            PaperStar().fill(MPWorldTone.yellow.deep).frame(width: 46, height: 46)
        default:
            MPIconTile(systemImage: item.icon, tone: item.tone, size: 46, filled: true)
        }
    }

    /// Kahramanın sorusu (Birlikte konuşalım, puansız), en büyük yazı boylarında.
    private func talkLine(_ text: String) -> some View {
        VStack(spacing: MPSpacing.xxs) {
            Text("Birlikte konuşalım").mpText(.footnote).foregroundStyle(MP.ReadTheme.cream.muted)
            Text(text).mpText(.supporting).fontWeight(.semibold).foregroundStyle(MP.C.introInk)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Birlikte konuşalım: \(text)")
    }

    // MARK: - Gece

    private var hasNightExtras: Bool {
        gamesOn || settings.bedtimeRoutine || !news.fresh.isEmpty || !news.freshStarLevels.isEmpty || !badges.isEmpty || !levels.isEmpty
            || StoryColophon.hasDedication(story)
    }

    private func nightPanel(_ geometry: EndingGeometry, _ safe: EdgeInsets) -> some View {
        let night = MP.ReadTheme.night
        // Oyun isteğe bağlı: "İyi geceler" onunla birlikte gelir, onu beklemez.
        let buttonStep = game?.isNight == true ? 1 : 4
        return EndingPanel(top: geometry.highTop, safe: safe) {
            VStack(spacing: MPSpacing.sm) {
                Text("Son").mpText(.cover).foregroundStyle(night.foreground)
                    .accessibilityAddTraits(.isHeader)
                    .opacity(player.step >= 1 ? 1 : 0)
                if game == .blanket {
                    Text(LocalizedStringKey(nightGame.isCovered ? StoryGameCopy.nightLamp : StoryGameCopy.nightBlanket))
                        .mpText(.section).foregroundStyle(night.foreground)
                        .multilineTextAlignment(.center)
                        .contentTransition(.opacity)
                        .animation(MP.M.slow, value: nightGame.isCovered)
                        .opacity(player.step >= 1 && !nightGame.isLampOut ? 1 : 0)
                }
                if game == .stars {
                    Text(LocalizedStringKey(stars.isDone ? StoryGameCopy.nightStarsDone : StoryGameCopy.nightStars))
                        .mpText(.section).foregroundStyle(night.foreground)
                        .multilineTextAlignment(.center)
                        .contentTransition(.opacity)
                        .animation(MP.M.slow, value: stars.isDone)
                        .opacity(player.step >= 1 ? 1 : 0)
                }
                Text(StoryEndingCopy.goodNight(story.childName, locale: interfaceLocale))
                    .mpText(.body).foregroundStyle(night.muted)
                    .multilineTextAlignment(.center)
                    .opacity(player.step >= 2 ? 1 : 0)
                if streak.currentStreak > 1 {
                    Text("\(streak.currentStreak) gün üst üste birlikte okudunuz.")
                        .mpText(.footnote).foregroundStyle(night.muted)
                        .multilineTextAlignment(.center)
                        .opacity(player.step >= 2 ? 1 : 0)
                }
            }
            VStack(spacing: MPSpacing.lg) {
                if let level = levels.last {
                    badgeRow("star.fill", tone: .yellow, title: level.title, caption: "Yeni yıldız katın")
                }
                if let badge = badges.first {
                    badgeRow(badge.icon, tone: badge.tone, title: badge.title,
                             caption: badges.count > 1 ? "Yeni rozet, \(badges.count - 1) tane daha" : "Yeni rozet")
                }
                // Akşam sırası yankılanır; masal az önce işaretlendi.
                if settings.bedtimeRoutine {
                    BedtimeRoutineCard(interactive: false, foreground: night.foreground, muted: night.muted)
                }
                if StoryColophon.hasDedication(story) { closingAndColophon(night) }
                SeriesEndingSection(story: story, theme: night, accent: night.foreground)
            }
            .opacity(player.step >= 3 ? 1 : 0)
        } action: {
            Group {
                if app.readerInOnboarding {
                    // İlk masal onboarding'de: ekran kararmaz, "İyi geceler" denmez;
                    // okuyucu kapanır ve hesap oluşturma gelir.
                    MPButton(title: StoryEndingCopy.onboardingNext, systemImage: "arrow.right", kind: .onColor,
                             size: .hero, fullWidth: true, action: onClose)
                } else {
                    MPButton(title: "İyi geceler", systemImage: "moon", kind: .onColor, size: .hero, fullWidth: true,
                             action: sayGoodNight)
                }
            }
            .opacity(player.step >= buttonStep ? 1 : 0)
            .disabled(player.step < buttonStep)
        }
        .overlay(alignment: .topLeading) {
            if game == .blanket {
                NightGameLayer(geometry: geometry, heroHeight: cast.hero.asleepHeight, ready: player.step >= 1, lively: moves,
                               game: $nightGame, cover: $cover) {
                    // İlk masalda okuyucuyu "Devam et" kapatır.
                    if !app.readerInOnboarding, !fadingToNight, !closed, isCurrent { sayGoodNight() }
                }
            } else if game == .stars {
                StarsGameLayer(geometry: geometry, safeTop: max(safe.top, readerSafeTop), heroHeight: cast.hero.asleepHeight,
                               ready: player.step >= 1, lively: moves, game: $stars)
            }
        }
    }

    /// Gece yaprağında rozet: kutucuk değil, kâğıda yakın tek satır.
    private func badgeRow(_ icon: String, tone: MPWorldTone, title: String, caption: String) -> some View {
        HStack(spacing: MPSpacing.md) {
            MPIconTile(systemImage: icon, tone: tone, size: 42, filled: false)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: MP.S.x1) {
                Text(title).mpText(.section).foregroundStyle(MP.ReadTheme.night.foreground)
                Text(caption).mpText(.footnote).foregroundStyle(MP.ReadTheme.night.muted)
            }
            Spacer(minLength: 0)
        }
        .padding(MPSpacing.md)
        .background(MP.ReadTheme.night.foreground.opacity(0.06), in: RoundedRectangle(cornerRadius: MPRadius.card))
        .accessibilityElement(children: .combine)
    }

    // MARK: - Bilgi ve künye

    /// Masalın sonunda tek bir gerçek bilgi (30 Ekim 2026), sessiz bir satır. Kaynak
    /// yalnızca varsa görünür ve tıklanmaz (çocuk alanında dış bağlantı yok).
    private func factLeaf(_ fact: StoryFact) -> some View {
        let paper = MP.ReadTheme.cream
        return VStack(spacing: MP.S.x1) {
            Text("Bunu biliyor muydun?").font(MP.F.labelSM(.semibold)).foregroundStyle(MP.C.introPurple)
            Text(fact.statement).mpText(.supporting).foregroundStyle(paper.foreground)
            if let source = fact.sourceName {
                Text("Kaynak: \(source)").font(MP.F.caption()).foregroundStyle(paper.muted)
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Bunu biliyor muydun? \(fact.statement)" + (fact.sourceName.map { " Kaynak: \($0)." } ?? ""))
    }

    /// Ritüel kapanışı (15 Aralık 2026) ve hemen altında künye: masaldan her
    /// akşam aynı cümleyle çıkılır.
    private func closingAndColophon(_ paper: MP.ReadTheme) -> some View {
        let ordinal = StoryColophon.ordinal(of: story, among: StoryGenerationManager.shared.stories)
        return VStack(spacing: MPSpacing.xs) {
            if let closing = StoryColophon.ritualClosing(for: story) { Text(closing) }
            Text(StoryColophon.colophon(childName: story.childName, ordinal: ordinal, language: story.language))
        }
        .font(MP.F.labelSM(.semibold))
        .foregroundStyle(paper.muted)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Karolardaki resimlerin ortası: kitaptan fırlayan oraya uçar.
private struct EarnedSpots: PreferenceKey {
    static var defaultValue: [String: Anchor<CGPoint>] { [:] }
    static func reduce(value: inout [String: Anchor<CGPoint>], nextValue: () -> [String: Anchor<CGPoint>]) {
        value.merge(nextValue()) { $1 }
    }
}

/// Kitaptan çıkıp karosuna uçan kazanılanlar; sahnenin saatiyle.
private struct EarnedFliers<Art: View>: View {
    @ObservedObject var player: EndingPlayer
    let tiles: [StoryEndingLeaf.Earned]
    let spots: [String: CGPoint]
    let geometry: EndingGeometry
    @ViewBuilder let art: (StoryEndingLeaf.Earned) -> Art

    var body: some View {
        if let start = player.start, !player.settled, case .earned = player.scene {
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSince(start)
                ZStack {
                    ForEach(Array(tiles.enumerated()), id: \.element.id) { i, item in
                        if let f = EndingMotion.flight(i, at: t), let goal = spots[item.id] {
                            let book = geometry.point(EndingSpot(x: EndingMotion.earnedBook.x, y: -84), top: geometry.earnedTop)
                            let path = CGFloat(f.path)
                            art(item)
                                .scaleEffect(0.4 + 0.7 * path)
                                .rotationEffect(.radians((1 - f.path) * -2.4))
                                .position(x: book.x + (goal.x - book.x) * path,
                                          y: book.y + (goal.y - book.y) * path - 70 * geometry.unit * CGFloat(f.arc))
                        }
                    }
                }
            }
        }
    }
}

/// Masal sonunun sözleri. Klasiklerde çocuğun adı yok: "Bravo, !" yazılmaz.
enum StoryEndingCopy {
    /// İlk masal onboarding'in içinde okununca tek yol hesap oluşturmaya gider.
    static let onboardingNext = "Devam et"
    static func bravo(_ name: String, locale: Locale = Locale(identifier: "tr_TR")) -> String {
        let n = name.trimmingCharacters(in: .whitespaces)
        return n.isEmpty ? MPAppLanguage.interfaceText("Bravo!", locale: locale) : MPAppLanguage.interfaceFormat("Bravo, %@!", locale: locale, n)
    }

    static func goodNight(_ name: String, locale: Locale = Locale(identifier: "tr_TR")) -> String {
        let n = name.trimmingCharacters(in: .whitespaces)
        return n.isEmpty ? MPAppLanguage.interfaceText("İyi geceler.", locale: locale) : MPAppLanguage.interfaceFormat("İyi geceler, %@.", locale: locale, n)
    }
}

/// Masal sonunda kazanılanların sırası (24 Kasım 2026): çıkartma, masalın rozeti,
/// yıldız, yeni kelimeler. Okuma süresi burada yok; o ebeveynin özetinde.
enum StoryEndingEarned {
    static func ids(isFinished: Bool, hasBadge: Bool, newWords: Int) -> [String] {
        var ids: [String] = []
        if !isFinished { ids.append("sticker") }
        if hasBadge { ids.append("badge") }
        if !isFinished { ids.append("star") }
        if newWords > 0 { ids.append("words") }
        return ids
    }
}
