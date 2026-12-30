import SwiftUI
import StoryEngine

/// Masal oluşturmanın üç sorusu (hareket seti; karar: 23 Aralık 2026, Batuhan).
enum CreationStage: Int {
    case friend, mode, topic

    /// Tepenin en üst noktası, ekran yüksekliğine oran. Büyük yazıda tepe
    /// yükselir, kartlara yer açılır.
    func hillTop(large: Bool) -> CGFloat {
        switch self {
        case .friend: large ? 0.42 : 0.567
        case .mode, .topic: large ? 0.3 : 0.45
        }
    }
}

/// Seçimlerin masal yazılıyor ekranına taşınan hâli: sahne orada sürer.
struct CreationOpening: Equatable {
    var actor: WorldActor?
    var mode: StoryMode?
    var sticker: String?
    /// "Kim gelsin?"te Sürpriz seçildi: gelen arkadaş ancak masal hazır olunca görünür.
    var isSurprise: Bool { actor == .surprise }
}

/// "Kim gelsin?", "ne yapalım?" ve konu, sayfa değişmeden tek dünyada: tepe
/// tekerlek gibi döner, seçilen arkadaş sahnede kalır, her cevap kitaba bir şey
/// ekler. Seçimi görünüm oynatır, kararı akış verir: `on...` çağrıları hareket
/// bittikten sonra gelir.
struct CreationWorldView: View {
    let stage: CreationStage
    let seats: [CreationSeat]
    private let startSeat: Int
    var newFriendIDs: Set<String> = []
    let childName: String
    /// Seçilen arkadaşın yazabildiği türler, ekran sırasıyla.
    let modes: [StoryMode]
    var emphasized: StoryMode?
    var readAllModes: Set<StoryMode> = []
    /// Tür ana sayfada seçildi: arkadaştan sonra konuya geçilir.
    var presetMode: StoryMode?
    let topicMode: StoryMode?
    let topics: [StoryTopicChoice]
    var lockedTopicIDs: Set<String> = []
    var profiles: [UserProfile] = []
    var authoredBands: [AgeBand] = []
    @Binding var selectedProfileID: UUID?
    let stepLabel: String
    let isBedtime: Bool
    /// Soru ve arkadaşın cümlesi kendiliğinden okunur (okul öncesi).
    var speaksItself = true
    /// Ebeveyn alanında ücretsiz hak notu.
    var note: String?
    let onFriend: (CreationSeat) -> Void
    /// Bu türden sonra konu sorulacak mı.
    let asksTopic: (StoryMode) -> Bool
    let onMode: (StoryMode) -> Void
    let onTopic: (String?) -> Void
    /// "Bana sürpriz yap": tür de sorulmaz. Yalnızca okuyan çocukta ve ebeveynde.
    var onSurprise: (() -> Void)?
    let onOpening: (CreationOpening) -> Void
    let onBack: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var wheel: SeatWheel
    @State private var hillTop: CGFloat = 1.02
    @State private var hillSteps = -1.0
    /// "Kim gelsin?"te onaylanan koltuk.
    @State private var picked: Int?
    /// Arkadaş sola geçti, kitap sahnede.
    @State private var onStage = false
    @State private var bookIn = false
    @State private var chosenMode: StoryMode?
    @State private var coverMode: StoryMode?
    /// Seçilen tür son soruydu: ardından masal yazılır.
    @State private var isLastAnswer = false
    @State private var chosenTopic: TopicPick?
    @State private var sticker: String?
    @State private var flight: CreationFlightCargo?
    @State private var flights = 0
    @State private var moves: [Int: Int] = [:]
    @State private var walk = Hop()
    @State private var bookHop = Hop()
    @State private var faceHop = Hop()
    @State private var paper = 0
    @State private var busy = false
    @State private var steps: Task<Void, Never>?
    @State private var frames = CreationFrames()

    static let space = "creationWorld"

    init(stage: CreationStage, seats: [CreationSeat], startSeat: Int = 0, newFriendIDs: Set<String> = [], childName: String,
         modes: [StoryMode], emphasized: StoryMode? = nil, readAllModes: Set<StoryMode> = [],
         presetMode: StoryMode? = nil, topicMode: StoryMode?, topics: [StoryTopicChoice], lockedTopicIDs: Set<String> = [],
         profiles: [UserProfile] = [], authoredBands: [AgeBand] = [], selectedProfileID: Binding<UUID?>,
         stepLabel: String, isBedtime: Bool, speaksItself: Bool = true, note: String? = nil,
         onFriend: @escaping (CreationSeat) -> Void, asksTopic: @escaping (StoryMode) -> Bool, onMode: @escaping (StoryMode) -> Void,
         onTopic: @escaping (String?) -> Void, onSurprise: (() -> Void)? = nil,
         onOpening: @escaping (CreationOpening) -> Void,
         onBack: @escaping () -> Void) {
        self.stage = stage
        self.seats = seats
        self.startSeat = startSeat
        self.newFriendIDs = newFriendIDs
        self.childName = childName
        self.modes = modes
        self.emphasized = emphasized
        self.readAllModes = readAllModes
        self.presetMode = presetMode
        self.topicMode = topicMode
        self.topics = topics
        self.lockedTopicIDs = lockedTopicIDs
        self.profiles = profiles
        self.authoredBands = authoredBands
        _selectedProfileID = selectedProfileID
        self.stepLabel = stepLabel
        self.isBedtime = isBedtime
        self.speaksItself = speaksItself
        self.note = note
        self.onFriend = onFriend
        self.asksTopic = asksTopic
        self.onMode = onMode
        self.onTopic = onTopic
        self.onSurprise = onSurprise
        self.onOpening = onOpening
        self.onBack = onBack
        _wheel = State(initialValue: SeatWheel(count: seats.count, seat: startSeat))
        // Arkadaş ana sayfada seçildiyse "Kim gelsin?" atlanır: o çoktan sahnededir.
        _picked = State(initialValue: stage == .friend ? nil : startSeat)
        _onStage = State(initialValue: stage != .friend)
    }

    private var isLarge: Bool { typeSize.isAccessibilitySize }
    private var seat: CreationSeat { seats[min(picked ?? wheel.seat, seats.count - 1)] }
    private var isNight: Bool { coverMode == .bedtime }
    private var ink: Color { isNight ? MP.C.introPaper : MP.C.introInk }
    private var skyColor: Color { coverMode?.worldSky ?? seat.actor.color }

    var body: some View {
        GeometryReader { geo in
            let safe = geo.safeAreaInsets
            let size = CGSize(width: geo.size.width, height: geo.size.height + safe.top + safe.bottom)
            world(size: size, safe: safe)
                .frame(width: size.width, height: size.height, alignment: .topLeading)
                .coordinateSpace(.named(Self.space))
                .offset(y: -safe.top)
        }
        .onAppear { arrive() }
        .onChange(of: stage) { old, new in roll(from: old, to: new) }
        .onChange(of: wheel.seat) { _, _ in seatChanged() }
        .onChange(of: seats.map(\.id)) { old, new in
            guard picked == nil else { return }
            wheel = wheel.reseated(from: old, to: new, startSeat: startSeat)
        }
        .onDisappear { steps?.cancel() }
        .task(id: stage) { await ask() }
    }

    // MARK: - Sahne

    private func world(size: CGSize, safe: EdgeInsets) -> some View {
        let geometry = HillGeometry(size: size)
        let top = hillTop * size.height
        let bookX = size.width * 0.752
        let bookWidth = min(size.width * 0.234, size.height * 0.11)
        return ZStack(alignment: .topLeading) {
            SpreadingSky(color: skyColor,
                         origin: onStage ? UnitPoint(x: 0.752, y: 0.38) : UnitPoint(x: 0.5, y: 0.9))

            if let coverMode, onStage {
                WorldAnswer(mode: coverMode, size: size.height * 0.16)
                    .id(coverMode)
                    .standing(at: CGPoint(x: size.width * 0.518, y: geometry.rimY(x: size.width * 0.518, top: top) + MP.S.x1))
                    .transition(.opacity)
            }

            HillWorld(top: top, turn: hillSteps * HillGeometry.step + wheel.position * CreationSeatPlace.gap,
                      sky: .clear, hill: MP.C.World.hillPaper, night: isNight, lively: !reduceMotion)

            cast(size: size, geometry: geometry, top: top)

            if onStage || bookIn {
                GroundShadow(width: bookWidth * 1.05)
                    .position(x: bookX, y: geometry.rimY(x: bookX, top: top) + MP.S.x1)
                    .opacity(bookIn ? 1 : 0)
                CreationBook(label: SeriesCopy.genitive(childName), actor: seat.actor, mode: coverMode,
                             sticker: sticker, width: bookWidth)
                    .hops(bookHop)
                    .rotationEffect(.degrees(bookIn ? 3 : 24))
                    .standing(at: CGPoint(x: bookX, y: geometry.rimY(x: bookX, top: top) + MP.S.x1))
                    .offset(y: bookIn || reduceMotion ? 0 : -size.height * 0.6)
                    .opacity(bookIn ? 1 : 0)
                    .zIndex(2)
            }

            if paper > 0 {
                PaperBurst()
                    .id(paper)
                    .position(x: size.width / 2, y: top - size.height * 0.16)
                    .zIndex(3)
            }

            panels(size: size, safe: safe, geometry: geometry, top: top)
                .zIndex(4)

            chrome(safe: safe).zIndex(5)

            // Hep ağaçta durur: saat yalnızca `flights` değişince yürür.
            MPClock(run: flights, seconds: MP.M.CreationBeat.stick) { t in
                if let flight, !reduceMotion {
                    CreationFlightView(cargo: flight, frame: .frame(at: t),
                                       target: CGPoint(x: flight.isSticker ? bookX + bookWidth * 0.39 : bookX,
                                                       y: geometry.rimY(x: bookX, top: top) - bookWidth * (flight.isSticker ? 0.17 : 0.66)),
                                       arc: size.height * (flight.isSticker ? 0.15 : 0.1))
                }
            }
            .allowsHitTesting(false)
            .zIndex(6)
        }
        .contentShape(Rectangle())
        .mpGesture(pull(width: size.width), including: stage == .friend && !busy ? .all : .subviews, settled: settleWheel)
    }

    /// Arkadaşlar tepede. Seçilince ötekiler tepenin ardına iner.
    private func cast(size: CGSize, geometry: HillGeometry, top: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(seats.enumerated()), id: \.element.id) { i, seat in
                let isPicked = picked == i
                let gone = picked != nil && !isPicked
                let near = abs(SeatWheel.offset(of: i, at: Double(wheel.turn), count: seats.count)) <= 1
                WorldActorFigure(actor: seat.actor, height: seat.actor.stature * size.height, move: moves[i, default: 0],
                                 sleepy: isPicked && isNight ? 1 : 0, lively: (near && !gone) || isPicked)
                    .contentShape(Rectangle())
                    .onTapGesture { moves[i, default: 0] += 1 }
                    .hops(isPicked ? walk : Hop())
                    .background(alignment: .bottom) {
                        GroundShadow(width: seat.actor.stature * size.height * 0.62).offset(y: MP.S.x1)
                    }
                    .modifier(CreationSeatPlace(seat: i, count: seats.count, geometry: geometry,
                                                position: wheel.position, top: top,
                                                travel: isPicked && onStage ? 1 : 0,
                                                sink: gone && !reduceMotion ? size.height * 0.4 : 0))
                    .opacity(gone && (reduceMotion || onStage) ? 0 : (hillSteps < 0 && reduceMotion ? 0 : 1))
                    .zIndex(isPicked ? 2 : 0)
                    .allowsHitTesting(!gone && !busy)
            }
            if picked != nil {
                Circle()
                    .fill(MP.C.World.hillPaper)
                    .frame(width: geometry.radius * 2, height: geometry.radius * 2)
                    .position(x: size.width / 2, y: top + geometry.radius)
                    .allowsHitTesting(false)
                    .transition(.identity)
                    .zIndex(1)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    // MARK: - Üst sıra ve soru

    private func chrome(safe: EdgeInsets) -> some View {
        VStack(spacing: MP.S.x1) {
            HStack(alignment: .top, spacing: 0) {
                MPCircleButton(systemImage: stage == .friend ? "xmark" : "chevron.left",
                               accessibilityLabel: stage == .friend ? "Kapat" : "Geri",
                               size: MPSize.minTouchKid, touch: MPSize.kidBackLarge,
                               fill: MP.C.introPaper) {
                    steps?.cancel()
                    onBack()
                }
                VStack(spacing: 0) {
                    JellyProgressBar(progress: progress,
                                     tint: isNight ? MP.C.introStar : MP.C.introPurple,
                                     track: isNight ? MP.C.World.shine : MP.C.World.ground)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(stepLabel)
                        .frame(maxWidth: PageWidth.bar)
                        // Kıvılcım çubuğu çerçevesinden uzun çizer: ortası düğmelerin ortasına gelir.
                        .padding(.top, MPSize.kidBackLarge / 2 - MP.S.x3)
                    if stage == .friend, StoryCreationSteps.showsChildPicker(profileCount: profiles.count) {
                        CreationChildPicker(profiles: profiles, authoredBands: authoredBands,
                                            selectedID: $selectedProfileID)
                            .padding(.top, MP.S.x4)
                    }
                }
                .frame(maxWidth: .infinity)
                MPCircleButton(systemImage: "speaker.wave.2.fill", accessibilityLabel: "Soruyu yeniden dinle",
                               size: MPSize.minTouchKid, touch: MPSize.kidBackLarge,
                               fill: MP.C.introPaper) {
                    MPSpeech.shared.speak(question)
                }
            }
            .mpClearsWindowButtons(after: MP.S.x1)
            .padding(.horizontal, MP.S.x1)

            WorldTitle(text: question.text, color: ink, style: stage == .friend ? .cover : .page,
                       delay: stage == .friend ? 0.3 : 0.5)
                .padding(.horizontal, MP.S.screenGutter)
                .animation(MP.M.gated(MP.M.slow), value: isNight)
            if let note, stage == .friend {
                Text(note).mpText(.footnote).foregroundStyle(ink)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, MP.S.screenGutter)
            }
        }
        .padding(.top, safe.top)
        .frame(maxWidth: .infinity)
    }

    private var progress: Double {
        switch stage {
        case .friend: presetMode == nil ? 1.0 / 3 : 0.5
        // Konu sorulmayacaksa tür kitaba konunca çubuk da dolar.
        case .mode: isLastAnswer ? 1 : 2.0 / 3
        case .topic: 1
        }
    }

    private var question: MPVoiceLine {
        switch stage {
        case .friend: return LittleCreationCopy.friendQuestion
        case .mode:
            if case .surprise = seat { return LittleCreationCopy.modeQuestion(friendName: nil) }
            return LittleCreationCopy.modeQuestion(friendName: seat.name, companionID: seat.id)
        case .topic: return LittleCreationCopy.topicQuestion(topicMode ?? .adventure)
        }
    }

    // MARK: - Paneller

    /// Üç panel de tepenin üstünde: tepe dönünce eskisi gider, yenisi gelir.
    private func panels(size: CGSize, safe: EdgeInsets, geometry: HillGeometry, top: CGFloat) -> some View {
        let gutter = max(MP.S.screenGutter, PageWidth.gutter(size.width))
        let inset = EdgeInsets(top: top + MP.S.x5, leading: gutter, bottom: safe.bottom + MP.S.x3, trailing: gutter)
        return ZStack {
            CreationFriendPanel(seats: seats, current: picked ?? wheel.seat, newFriendIDs: newFriendIDs,
                                hop: faceHop, onFace: turn(to:), onChoose: chooseFriend)
                .padding(inset)
                .onHillWheel(offset: CreationStage.friend.rawValue - stage.rawValue, top: top,
                             geometry: geometry, reduceMotion: reduceMotion)
            CreationModePanel(modes: modes, emphasized: emphasized, readAllModes: readAllModes,
                              chosen: chosenMode, isShown: stage == .mode, frames: frames, onChoose: choose(mode:),
                              onSurprise: seat == .surprise && modes.count > 1 ? onSurprise : nil)
                .padding(inset)
                .onHillWheel(offset: CreationStage.mode.rawValue - stage.rawValue, top: top,
                             geometry: geometry, reduceMotion: reduceMotion)
            CreationTopicPanel(mode: topicMode ?? .adventure, topics: topics, lockedTopicIDs: lockedTopicIDs,
                               chosen: chosenTopic, isShown: stage == .topic, frames: frames, onChoose: choose(topic:))
                .padding(inset)
                .onHillWheel(offset: CreationStage.topic.rawValue - stage.rawValue, top: top,
                             geometry: geometry, reduceMotion: reduceMotion)
        }
        .frame(width: size.width, height: size.height)
        // Kapalı düğme griye döner; sahne oynarken renkler kalsın, dokunuşu `busy` keser.
        .allowsHitTesting(!busy)
    }

    // MARK: - Çark

    private func pull(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: MP.S.x3)
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) || wheel.drag != 0 else { return }
                wheel.drag = SeatWheel.seats(dragged: value.translation.width, width: width)
            }
            .onEnded { _ in
                withAnimation(reduceMotion ? MP.M.base : MP.M.Hill.settle) { wheel.release() }
            }
    }

    /// Kaydırma yarıda kesildi (ikinci parmak, düğmeye basılması): çark iki
    /// koltuk arasında kalmaz. Arkadaş seçildiyse ona, yoksa en yakına oturur.
    private func settleWheel() {
        guard wheel.drag != 0 else { return }
        withAnimation(reduceMotion ? MP.M.base : MP.M.Hill.settle) {
            if let picked { wheel.go(to: picked) } else { wheel.release() }
        }
    }

    private func turn(to seat: Int) {
        guard !busy else { return }
        guard seat != wheel.seat else { moves[seat, default: 0] += 1; return }
        withAnimation(reduceMotion ? MP.M.base : MP.M.Hill.settle) { wheel.go(to: seat) }
    }

    /// Yeni arkadaş öne geldi: kendi hareketini yapar ve kendini tanıtır.
    private func seatChanged() {
        guard stage == .friend, picked == nil else { return }
        MPHaptics.selection()
        faceHop.jump(MP.S.x2)
        let front = wheel.seat
        run {
            try await Task.sleep(for: .seconds(0.4))
            moves[front, default: 0] += 1
            if speaksItself, let intro = seats[front].intro { MPSpeech.shared.speak(intro) } else { MPSpeech.shared.stop() }
        }
    }

    // MARK: - Adımlar

    private func arrive() {
        withAnimation(reduceMotion ? MP.M.base : MP.M.Hill.roll) {
            hillTop = stage.hillTop(large: isLarge)
            hillSteps = Double(stage.rawValue)
        }
        run {
            if stage != .friend {
                try await Task.sleep(for: .seconds(0.45))
                withAnimation(reduceMotion ? MP.M.base : MP.M.pop) { bookIn = true }
            }
            try await Task.sleep(for: .seconds(0.9))
            moves[wheel.seat, default: 0] += 1
        }
    }

    private func roll(from old: CreationStage, to new: CreationStage) {
        // Hareket oynarken geri dönüldüyse yarım kalan seçim sonradan gelmesin.
        steps?.cancel()
        busy = false
        MPSound.play(.page)
        withAnimation(reduceMotion ? MP.M.base : MP.M.Hill.roll) {
            hillTop = new.hillTop(large: isLarge)
            hillSteps = Double(new.rawValue)
            onStage = new != .friend
            if new == .friend { bookIn = false }
            // Tür ana sayfada seçildiyse resmi kitaba şimdi konur.
            coverMode = new == .topic ? coverMode ?? topicMode : nil
            sticker = nil
            isLastAnswer = false
            if new == .friend { picked = nil }
        }
        flight = nil
        chosenTopic = nil
        if new != .topic { chosenMode = nil }
        guard old == .friend, !reduceMotion else {
            if old == .friend { withAnimation(MP.M.base) { bookIn = true } }
            return
        }
        walk.jump(MP.S.x7, steps: 3)
        run {
            try await Task.sleep(for: .seconds(0.45))
            withAnimation(MP.M.pop) { bookIn = true }
        }
    }

    private func chooseFriend() {
        guard !busy, stage == .friend else { return }
        busy = true
        MPSpeech.shared.stop()
        MPHaptics.selection()
        MPSound.play(.twinkle)
        let seat = seat, index = wheel.seat
        withAnimation(reduceMotion ? MP.M.base : MP.M.slow) { picked = index }
        moves[index, default: 0] += 1
        if !isBedtime, !reduceMotion { paper += 1 }
        run {
            try await Task.sleep(for: .seconds(reduceMotion ? MP.M.RagiBeat.reveal : MP.M.CreationBeat.friend))
            if let presetMode { onOpening(CreationOpening(actor: seat.actor, mode: presetMode)) }
            onFriend(seat)
        }
    }

    private func choose(mode: StoryMode) {
        guard !busy, stage == .mode else { return }
        busy = true
        MPSpeech.shared.stop()
        withAnimation(MP.M.gated(MP.M.base)) { chosenMode = mode }
        send(CreationFlightCargo(kind: .picture(mode), from: frames.rects[mode.rawValue]))
        run {
            try await land {
                coverMode = mode
                // Resim kitaba konunca sorulur: dokunuşun kendi hareketi beklemez.
                isLastAnswer = !asksTopic(mode)
            }
            if mode != .bedtime, let picked { moves[picked, default: 0] += 1 }
            let total = mode == .bedtime ? MP.M.CreationBeat.modeNight : MP.M.CreationBeat.mode
            try await Task.sleep(for: .seconds(total - MP.M.CreationBeat.stick))
            onOpening(CreationOpening(actor: seat.actor, mode: mode))
            onMode(mode)
        }
    }

    private func choose(topic: StoryTopicChoice?) {
        guard !busy, stage == .topic else { return }
        busy = true
        MPSpeech.shared.stop()
        let pick = topic.map { TopicPick.topic($0.id) } ?? .any
        let symbol = topic?.symbol ?? TopicSticker.any
        withAnimation(MP.M.gated(MP.M.base)) { chosenTopic = pick }
        send(CreationFlightCargo(kind: .sticker(symbol), from: frames.rects[pick.key]))
        run {
            try await land { sticker = symbol }
            MPSound.play(.twinkle)
            if let picked { moves[picked, default: 0] += 1 }
            try await Task.sleep(for: .seconds(MP.M.CreationBeat.topic - MP.M.CreationBeat.stick))
            onOpening(CreationOpening(actor: seat.actor, mode: topicMode, sticker: symbol))
            onTopic(topic?.id)
        }
    }

    private func send(_ cargo: CreationFlightCargo) {
        guard !reduceMotion, cargo.from != nil else { return }
        flight = cargo
        flights += 1
    }

    /// Resim kitaba kondu: kitap esner, tek vuruş gelir.
    private func land(_ change: @escaping () -> Void) async throws {
        try await Task.sleep(for: .seconds(reduceMotion ? 0.1 : MP.M.CreationBeat.stick))
        flight = nil
        MPHaptics.selection()
        bookHop.jump(MP.S.x3)
        withAnimation(reduceMotion ? MP.M.base : MP.M.slow) { change() }
    }

    /// Bir seferde tek sıra oynar; ekrandan çıkınca ve geri dönünce durur.
    private func run(_ work: @escaping @MainActor () async throws -> Void) {
        steps?.cancel()
        steps = Task { @MainActor in try? await work() }
    }

    /// Soru, önceki cümle bitince bir kez okunur. Konu sorusunun stüdyo kaydı
    /// yok: yalnızca hoparlöre dokununca okunur.
    private func ask() async {
        guard speaksItself, stage != .topic else { return }
        do {
            try await Task.sleep(for: .seconds(0.7))
            for _ in 0..<20 where MPSpeech.shared.isSpeaking {
                try await Task.sleep(for: .milliseconds(200))
            }
        } catch { return }
        MPSpeech.shared.speak(question)
    }
}

/// Seçilen konu ya da "Fark etmez".
enum TopicPick: Equatable {
    case topic(String), any

    var key: String {
        switch self {
        case .topic(let id): "topic-\(id)"
        case .any: "topic-any"
        }
    }
}

/// Kartların sahnedeki yerleri; uçuşun başladığı nokta. Bilerek gözlenmez:
/// yer değişince ekran yeniden çizilmez.
final class CreationFrames {
    var rects: [String: CGRect] = [:]
}

/// Karttan kitaba uçan resim ya da çıkartma.
struct CreationFlightCargo: Equatable {
    enum Kind: Equatable { case picture(StoryMode), sticker(String) }
    let kind: Kind
    let from: CGRect?

    var isSticker: Bool {
        if case .sticker = kind { return true }
        return false
    }
}

private struct CreationFlightView: View {
    let cargo: CreationFlightCargo
    let frame: CreationFlight
    let target: CGPoint
    let arc: CGFloat

    var body: some View {
        if frame.shown, let from = cargo.from {
            let u = CGFloat(frame.path)
            let lift = CGFloat(frame.arc)
            Group {
                switch cargo.kind {
                case .picture(let mode):
                    ModeScene(mode: mode)
                        .frame(width: MPSize.choiceRowKid, height: MPSize.choiceRowKid)
                        .clipShape(RoundedRectangle(cornerRadius: MP.R.sm, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: MP.R.sm, style: .continuous)
                            .strokeBorder(MP.C.introPaper, lineWidth: MP.E.width))
                case .sticker(let symbol):
                    TopicSticker(symbol: symbol, size: MP.S.x8)
                }
            }
            .rotationEffect(.degrees(Double(360 * u)))
            .scaleEffect(1 + lift * (cargo.isSticker ? 0.9 : 0.3))
            .position(x: from.midX + (target.x - from.midX) * u,
                      y: from.midY + (target.y - from.midY) * u - arc * lift)
        }
    }
}

/// Bir koltuğun yeri: çarkta tepenin yayında, seçilince solda.
struct CreationSeatPlace: ViewModifier, Animatable {
    /// İki koltuk arası, radyan.
    static let gap = 0.31

    let seat: Int
    let count: Int
    let geometry: HillGeometry
    var position: Double
    var top: CGFloat
    /// 0 çarkta, 1 sahnenin solunda.
    var travel: CGFloat
    var sink: CGFloat

    var animatableData: AnimatablePair<AnimatablePair<Double, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(AnimatablePair(position, top), AnimatablePair(travel, sink)) }
        set {
            position = newValue.first.first
            top = newValue.first.second
            travel = newValue.second.first
            sink = newValue.second.second
        }
    }

    func body(content: Content) -> some View {
        let offset = SeatWheel.offset(of: seat, at: position, count: count)
        let angle = offset * Self.gap
        let near = CGFloat(SeatWheel.nearness(offset))
        let onRim = geometry.rimPoint(angle: angle, top: top)
        let leftX = geometry.size.width * 0.284
        let left = CGPoint(x: leftX, y: geometry.rimY(x: leftX, top: top))
        let scale = (0.72 + 0.28 * near) * (1 - travel) + 0.66 * travel
        content
            .scaleEffect(scale, anchor: .bottom)
            .rotationEffect(.radians(angle * Double(1 - travel)), anchor: .bottom)
            .standing(at: CGPoint(x: onRim.x + (left.x - onRim.x) * travel,
                                  y: onRim.y + (left.y - onRim.y) * travel + MP.S.x1 + sink))
            .opacity(abs(offset) < 1.7 ? 1 : 0)
    }
}

extension View {
    /// Alt kenarının ortası verilen noktada durur; yerleşimde yer kaplamaz.
    func standing(at foot: CGPoint) -> some View {
        fixedSize().frame(width: 0, height: 0, alignment: .bottom).position(foot)
    }
}
