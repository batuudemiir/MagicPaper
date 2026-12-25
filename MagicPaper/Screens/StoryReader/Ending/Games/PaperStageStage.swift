import SwiftUI

/// Kâğıt sahnenin çizimi: yukarıda masal yerinin resmi, altında yerler, arkadaşlar ve
/// eşyalar. "Masalı anlat"ta tepsi iner, üç soru gelir, sonunda perde kapanır.
struct PaperStageStage: View {
    let scene: StoryGameScene

    @EnvironmentObject private var host: StoryGameHost
    @Environment(\.locale) private var locale
    @State private var game: PaperStageGame
    @State private var art: [String: UIImage] = [:]
    @State private var held: String?
    @State private var pulled = CGSize.zero
    @State private var hops: [String: Hop] = [:]
    @State private var curtain = 0.0
    @State private var askedAt = Date.distantPast

    private static let hill = 318.0

    init(scene: StoryGameScene) {
        self.scene = scene
        _game = State(initialValue: PaperStageGame(settingID: scene.settingID, seed: scene.seed))
    }

    /// Yatayda sahne solda, tepsi ve düğme sağda.
    private var isWide: Bool { scene.space.size.width > scene.space.size.height }
    private var space: StoryGameSpace {
        guard isWide else { return scene.space }
        let size = scene.space.size, side = max(scene.safe.leading + MPSpacing.sm, StoryPageView.gutter)
        // Sağda altı eşya yan yana dokunulabilir kalır.
        let room = size.width - side * 2 - StoryPageView.gutter - 6 * MPSize.minTouchHero
        let unit = max(0.5, min(size.height / 340, room / PaperStageGame.stage.width))
        return StoryGameSpace(size: size, unit: unit,
                              origin: CGPoint(x: side - PaperStageGame.stage.minX * unit, y: size.height - 340 * unit))
    }
    /// Tepsinin ve düğmenin durduğu sütun.
    private var column: (midX: CGFloat, width: CGFloat) {
        guard isWide else { return (space.size.width / 2, space.size.width - MPSpacing.sm) }
        let left = stage.maxX + StoryPageView.gutter, right = space.size.width - max(scene.safe.trailing, StoryPageView.gutter)
        return ((left + right) / 2, max(0, right - left))
    }
    private var bottomPadding: CGFloat { max(scene.safe.bottom, MPSpacing.md) + MPSpacing.sm }
    /// Tepsinin satırları: 0 yerler, 1 arkadaşlar, 2 eşyalar.
    private func rowY(_ row: Int) -> CGFloat {
        let pitch = isWide ? MPSize.minTouchHero : max(space.length(54), MPSize.minTouchHero)
        guard isWide else { return space.point(0, 350).y + CGFloat(row) * pitch }
        let button = space.size.height - bottomPadding - MPSize.minTouchHero - MPSpacing.sm
        return button - (2.5 - CGFloat(row)) * pitch
    }
    /// Anlatırken sahne biraz iner: üstte soruya yer açılır.
    private var sink: CGFloat { game.isTelling && !isWide ? space.length(46) : 0 }
    private var motion: Animation { scene.lively ? MP.M.spring : MP.M.base }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillWorld(top: space.point(0, Self.hill).y, turn: 0, sky: .clear, hill: MP.C.World.hillPaper, lively: scene.lively)
            backdrop
            if !game.isTelling { places.transition(tray) }
            ForEach(game.pieces) { piece in
                if game.onStage[piece.id] != nil || !game.isTelling {
                    figure(piece).transition(tray)
                }
            }
            // Öndeki parçalar `zIndex`leriyle sıralı; perde, soru ve düğme onların üstünde.
            if curtain > 0 { curtains.zIndex(900) }
            title.zIndex(910)
            controls.zIndex(910)
        }
        .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
        .task {
            let pieces = game.pieces, places = game.places
            art = await Self.cutOuts(pieces, places)
            host.say(StoryGameCopy.stagePlace)
        }
    }

    private var tray: AnyTransition {
        scene.lively ? .move(edge: .bottom).combined(with: .opacity) : .opacity
    }

    private static func cutOuts(_ pieces: [PaperStageGame.Piece], _ places: [String]) async -> [String: UIImage] {
        var art = await StoryGameArt.load(pieces.filter { !$0.isFriend }.map(\.id), side: 260)
        let friends = pieces.filter(\.isFriend).compactMap { piece in
            WorldFriend(rawValue: piece.id).map { (piece.id, $0.assetName) }
        }
        let loaded = art
        art = await Task.detached(priority: .userInitiated) {
            var cut = loaded.mapValues { StoryGameArt.cutOut($0, edge: 10) }
            for (id, asset) in friends {
                if let image = UIImage(named: asset) { cut[id] = StoryGameArt.cutOut(StoryGameArt.trimmed(image, side: 420), edge: 14) }
            }
            for place in places {
                if let image = UIImage(named: "story_map_\(place)") {
                    cut[place] = StoryGameArt.cutOut(StoryGameArt.trimmed(image, side: 800), edge: 14)
                }
            }
            return cut
        }.value
        return art
    }

    // MARK: - Oyun

    private func change(_ step: (inout PaperStageGame) -> Void) {
        host.touched()
        withAnimation(motion) {
            held = nil
            pulled = .zero
            step(&game)
        }
    }

    private func choose(_ index: Int) {
        change { $0.choosePlace(index) }
        host.settle(.page)
        if game.onStage.isEmpty { host.say(StoryGameCopy.stageWho) }
    }

    private func put(_ piece: PaperStageGame.Piece, at point: CGPoint?) {
        change { $0.put(piece.id, at: point) }
        guard game.onStage[piece.id] != nil else { return }
        host.settle(.earned)
        hop(piece)
        if host.line == StoryGameCopy.stagePlace { host.say(StoryGameCopy.stageWho) }
    }

    private func hop(_ piece: PaperStageGame.Piece) {
        hops[piece.id, default: Hop()].jump(space.length(20))
    }

    private func tap(_ piece: PaperStageGame.Piece) {
        host.touched()
        if game.onStage[piece.id] == nil { put(piece, at: nil) } else { hop(piece) }
    }

    /// "Masalı anlat", "Sonra", "Masal bitti".
    private func forward() {
        // Çift dokunuş soruyu atlatmaz.
        guard Date().timeIntervalSince(askedAt) > 0.6, !game.isDone else { return }
        askedAt = Date()
        host.touched()
        withAnimation(scene.lively ? MP.M.Hill.settle : MP.M.slow) {
            if game.isTelling { game.next() } else { game.tell() }
        }
        MPSound.play(.page)
        if let question = game.question, question < PaperStageGame.questions {
            host.say(StoryGameCopy.stageQuestions[question])
            // Sahnedekiler soldan sağa birer kez zıplar.
            let row = game.pieces.filter { game.onStage[$0.id] != nil }
                .sorted { game.onStage[$0.id]!.x < game.onStage[$1.id]!.x }
            Task {
                for piece in row {
                    try? await Task.sleep(for: .milliseconds(160))
                    hop(piece)
                }
            }
            return
        }
        host.say(StoryGameCopy.stageDone)
        withAnimation(scene.lively ? .easeInOut(duration: MP.M.StoryGameBeat.curtain) : MP.M.slow) { curtain = 1 }
        Task {
            try? await Task.sleep(for: .seconds(MP.M.StoryGameBeat.end))
            host.finish()
        }
    }

    // MARK: - Sahne

    private var stage: CGRect {
        let rect = PaperStageGame.stage, corner = space.point(rect.minX, rect.minY)
        return CGRect(x: corner.x, y: corner.y + sink, width: space.length(rect.width), height: space.length(rect.height))
    }

    private var backdrop: some View {
        ZStack {
            GroundShadow(width: stage.width * 0.95).offset(y: stage.height / 2)
            if let image = art[game.places[game.place]] {
                Image(uiImage: image).resizable().scaledToFit()
                    .id(game.place)
                    .transition(scene.lively ? .scale(scale: 0.86, anchor: .bottom).combined(with: .opacity) : .opacity)
            }
        }
        .frame(width: stage.width, height: stage.height, alignment: .bottom)
        .position(x: stage.midX, y: stage.midY)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var curtains: some View {
        PaperCurtain(closed: curtain)
            .frame(width: stage.width + space.length(16), height: stage.height + space.length(18))
            .position(x: stage.midX, y: stage.midY)
            .accessibilityHidden(true)
    }

    @ViewBuilder private var title: some View {
        if let line = host.line {
            // Alt kenarı sahnenin üstünde sabit: ikinci satır yukarı açılır, perdeye binmez.
            let bottom = max(stage.minY - space.length(9) - MP.S.x2, scene.safe.top + MP.S.tapMin)
            WorldTitle(text: line.text, style: game.isTelling && !isWide ? .page : .section)
                .minimumScaleFactor(0.7)
                // Sol üstteki kapat düğmesine değmez.
                .padding(.horizontal, isWide ? MP.S.tapMin : MP.S.tapMin + StoryPageView.gutter)
                .frame(width: isWide ? stage.width : space.size.width, height: bottom, alignment: .bottom)
                .offset(x: isWide ? stage.minX : 0)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder private var controls: some View {
        if !game.isDone {
            VStack(spacing: MPSpacing.md) {
                if let question = game.question {
                    Text(LocalizedStringKey(StoryGameCopy.stageHint)).mpText(.supporting)
                        .foregroundStyle(MP.ReadTheme.cream.muted)
                        .multilineTextAlignment(.center)
                    HStack(spacing: MPSpacing.sm) {
                        ForEach(0..<PaperStageGame.questions, id: \.self) { i in
                            Circle().fill(i <= question ? MP.C.introPurple : MP.C.World.edgeLilac)
                                .frame(width: i == question ? MP.S.x3 : MP.S.x2, height: i == question ? MP.S.x3 : MP.S.x2)
                        }
                    }
                    .accessibilityHidden(true)
                }
                if !game.onStage.isEmpty {
                    MPButton(title: buttonTitle, size: .hero, fullWidth: true, action: forward)
                        .gameNudge(game.isTelling == false && host.nudge != .none, lively: scene.lively)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: 560)
            .padding(.horizontal, isWide ? 0 : StoryPageView.gutter)
            .padding(.bottom, bottomPadding)
            .frame(width: isWide ? column.width : space.size.width, height: space.size.height, alignment: .bottom)
            .position(x: column.midX, y: space.size.height / 2)
        }
    }

    private var buttonTitle: String {
        guard let question = game.question else { return "Masalı anlat" }
        return question < PaperStageGame.questions - 1 ? "Sonra" : "Masal bitti"
    }

    // MARK: - Tepsi

    /// Tepsinin aralığı: dokunma alanı ekrana sığdığı kadar geniş kalır.
    private func gap(_ units: Double, count: Int) -> CGFloat {
        min(max(space.length(units), MPSize.minTouchHero), column.width / CGFloat(count))
    }

    private var places: some View {
        ForEach(Array(game.places.enumerated()), id: \.element) { i, place in
            let side = space.length(38), isOn = game.place == i
            Button { choose(i) } label: {
                ZStack {
                    Circle().fill(isOn ? MP.C.introPurple : MP.C.introPaper)
                    if let image = art[place] {
                        Image(uiImage: image).resizable().scaledToFill()
                            .frame(width: side * 0.84, height: side * 0.84)
                            .clipShape(Circle())
                    }
                }
                .frame(width: side, height: side)
                .frame(width: gap(46, count: 5), height: MPSize.minTouchHero)
                .contentShape(Rectangle())
            }
            .buttonStyle(MPPressStyle())
            .gameNudge(host.nudge != .none && game.onStage.isEmpty && host.line == StoryGameCopy.stagePlace, lively: scene.lively)
            .accessibilityLabel("Yer \(i + 1)")
            .accessibilityAddTraits(isOn ? .isSelected : [])
            .position(x: column.midX + CGFloat(i - 2) * gap(46, count: 5), y: rowY(0))
        }
    }

    private func aspect(_ piece: PaperStageGame.Piece) -> CGFloat {
        art[piece.id].map { $0.size.height / $0.size.width } ?? 1
    }

    private func trayHeight(_ piece: PaperStageGame.Piece) -> CGFloat {
        space.length(piece.isFriend ? 46 : min(40, 38 * Double(aspect(piece))))
    }

    /// Aşağıdaki parça yakındır: büyür.
    private func stageHeight(_ piece: PaperStageGame.Piece, y: Double) -> CGFloat {
        let near = min(1, max(0, (y - 150) / 170)) * 0.55 + 0.62
        let tall = WorldFriend(rawValue: piece.id).map { 96 * EndingHero.friend($0).height / 150 } ?? min(56, 50 * Double(aspect(piece)))
        return space.length(tall * near)
    }

    /// Tepsideki yeri, ayağından.
    private func home(_ piece: PaperStageGame.Piece) -> CGPoint {
        let row = game.pieces.filter { $0.isFriend == piece.isFriend }
        let i = CGFloat(row.firstIndex(of: piece) ?? 0) - CGFloat(row.count - 1) / 2
        return CGPoint(x: column.midX + i * gap(piece.isFriend ? 50 : 43, count: row.count),
                       y: rowY(piece.isFriend ? 1 : 2) + trayHeight(piece) / 2)
    }

    private func figure(_ piece: PaperStageGame.Piece) -> some View {
        let spot = game.onStage[piece.id], isHeld = held == piece.id
        let rest = spot.map { space.point($0.x, $0.y) }.map { CGPoint(x: $0.x, y: $0.y + sink) } ?? home(piece)
        let foot = CGPoint(x: rest.x + (isHeld ? pulled.width : 0), y: rest.y + (isHeld ? pulled.height : 0))
        let now = space.units(foot)
        let onStage = isHeld ? PaperStageGame.stage.contains(CGPoint(x: now.x, y: now.y - 26)) : spot != nil
        let height = onStage ? stageHeight(piece, y: spot != nil && !isHeld ? spot!.y : now.y) : trayHeight(piece) * (isHeld ? 1.25 : 1)
        let isFirst = game.onStage.isEmpty && host.line == StoryGameCopy.stageWho && piece == game.pieces.first
        return Group {
            if let image = art[piece.id] {
                Image(uiImage: image).resizable().scaledToFit().frame(height: height)
            } else {
                Color.clear.frame(width: height, height: height)
            }
        }
        .background(alignment: .bottom) {
            if onStage { GroundShadow(width: height / aspect(piece) * 0.8) }
        }
        .hops(hops[piece.id] ?? Hop())
        .gameNudge(isFirst && host.nudge != .none, lively: scene.lively)
        .frame(minWidth: spot == nil ? gap(piece.isFriend ? 50 : 43, count: piece.isFriend ? 5 : 6) : MPSize.minTouchHero,
               minHeight: MPSize.minTouchHero, alignment: .bottom)
        .contentShape(Rectangle())
        .mpGesture(drag(piece, from: rest), settled: { letGo(piece) })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label(piece, onStage: spot != nil))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            // Anlatırken parça yerinde kalır, dokununca zıplar.
            if spot == nil || game.isTelling { tap(piece) } else { change { $0.takeBack(piece.id) } }
        }
        .standing(at: foot)
        .zIndex(isHeld ? 1000 : spot.map { $0.y } ?? 0)
    }

    private func label(_ piece: PaperStageGame.Piece, onStage: Bool) -> String {
        let name = MPAppLanguage.interfaceText(piece.name, locale: locale)
        if game.isTelling { return name }
        return MPAppLanguage.interfaceFormat(onStage ? "%@, tepsiye döndür" : "%@, sahneye çıkar", locale: locale, name)
    }

    private func drag(_ piece: PaperStageGame.Piece, from rest: CGPoint) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                guard !game.isTelling, held == nil || held == piece.id else { return }
                guard held != nil || hypot(value.translation.width, value.translation.height) >= StoryGameSpace.tapSlop else { return }
                host.touched()
                held = piece.id
                pulled = value.translation
            }
            .onEnded { value in
                if hypot(value.translation.width, value.translation.height) < StoryGameSpace.tapSlop { return tap(piece) }
                guard !game.isTelling, held == piece.id else { return }
                let at = space.units(CGPoint(x: rest.x + value.translation.width, y: rest.y + value.translation.height))
                put(piece, at: at)
            }
    }

    private func letGo(_ piece: PaperStageGame.Piece) {
        guard held == piece.id else { return }
        withAnimation(MP.M.gated(motion)) {
            held = nil
            pulled = .zero
        }
    }
}

/// İki yandan kapanan kâğıt perde.
private struct PaperCurtain: View, Animatable {
    var closed: Double

    var animatableData: Double {
        get { closed }
        set { closed = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let folds = 6, half = size.width / 2, width = 0.06 * half + 0.94 * half * closed
            for side in [0, 1] {
                for i in 0..<folds {
                    let fold = width / Double(folds), x = fold * Double(i)
                    let left = side == 0 ? x : size.width - x - fold
                    let deep = i.isMultiple(of: 2)
                    let bottom = size.height - (deep ? 0 : 6)
                    context.fill(Path(roundedRect: CGRect(x: left - 0.5, y: 8, width: fold + 1, height: bottom - 8), cornerRadius: 5),
                                 with: .color(deep ? MP.C.Creation.box : MP.C.Creation.boxLid))
                }
            }
            context.fill(Path(roundedRect: CGRect(x: 0, y: 0, width: size.width, height: 16), cornerRadius: 8),
                         with: .color(MP.C.Creation.boxLid))
        }
    }
}
