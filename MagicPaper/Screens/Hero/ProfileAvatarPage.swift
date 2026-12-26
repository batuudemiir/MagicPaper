import SwiftUI

// Profilini düzenle (karar: 26 Aralık 2026, Batuhan, oynanabilir taslak üzerinden).
// 23 Kasım'daki pencerenin yerine tam sayfa: seçilen arkadaş tepede kendi hareketini
// yapar, resmi yanındaki şövalededir. Kaydedince resim Profil'deki yerine uçar.

/// Çocuğun profil resmi: beş arkadaş, her birinin dört resmi. Geri kaydetmeden kapatır.
struct ProfileAvatarPage: View {
    let profile: UserProfile
    let onClose: () -> Void

    @EnvironmentObject private var app: MPAppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var shown = false
    @State private var selected = ProfileAvatar.defaultAvatar
    /// Tuval çevrilirken arkada kalan resim.
    @State private var previous = ProfileAvatar.defaultAvatar
    /// Kayıtlı resim; hiç seçilmediyse boş, Tarçın da kaydedilebilir.
    @State private var saved: ProfileAvatar?
    @State private var flips = 0
    @State private var taps: [String: Int] = [:]
    /// Şövaledeki resmin ekrandaki yeri; uçuş buradan başlar.
    @State private var easel = CGRect.zero
    @State private var flight: (from: CGRect, to: CGRect)?
    @State private var flown = 0

    private var friend: WorldFriend { WorldFriend(rawValue: selected.character.rawValue) ?? .tarcin }
    private var still: Bool { reduceMotion || holdsStill }

    var body: some View {
        ZStack {
            page
                .opacity(shown ? 1 : 0)
            if let flight {
                FlyingPortrait(avatar: selected, from: flight.from, to: flight.to, run: flown)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { close() }
        .onAppear {
            let stored = ProfileAvatar.named(HeroLookStore().look(for: profile.id)?.avatar)
            saved = stored
            selected = stored ?? ProfileAvatar.defaultAvatar
            previous = selected
            withAnimation(MP.M.easeOut) { shown = true }
        }
    }

    private var page: some View {
        HillPaperPage(sky: RoomSky(color: friend.color), sceneHeight: EaselScene.height, spacing: MPSpacing.xl) {
            header
        } scene: { stage in
            EaselScene(friend: friend, avatar: selected, previous: previous, flips: flips,
                       isEmpty: flight != nil, stage: stage) { easel = $0 }
        } content: {
            friends
            portraits
            MPButton(title: "Kaydet", size: .hero, fullWidth: true, chunky: true, action: save)
                .disabled(selected == saved || flight != nil)
                .padding(.bottom, MP.E.widthLG)
        }
    }

    private var header: some View {
        HStack(spacing: MPSpacing.md) {
            MPCircleButton(systemImage: "chevron.left", accessibilityLabel: "Geri", action: close)
            Text("Profilini düzenle").mpText(.section).foregroundStyle(MP.C.introInk)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
        }
    }

    // MARK: - Seçimler

    private var friends: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: MPSpacing.xs, alignment: .top),
                            count: typeSize.isAccessibilitySize ? 2 : 5)
        return LazyVGrid(columns: columns, spacing: MPSpacing.sm) {
            ForEach(Array(WorldFriend.allCases.enumerated()), id: \.element) { index, item in
                let isOn = item == friend
                Button { choose(item) } label: {
                    VStack(spacing: MPSpacing.xxs) {
                        ProfileAvatarFace(avatar: Self.portraits(of: item)[0], circle: true)
                            .aspectRatio(1, contentMode: .fit)
                            .frame(maxWidth: 88)
                            .overlay(Circle().strokeBorder(isOn ? MPColor.actionPrimary : .clear, lineWidth: 3))
                            .mpPose(on: taps[item.rawValue, default: 0], seconds: MP.M.HopBeat.total,
                                    anchor: .bottom, pose: MPMoment.hop(at:))
                        Text(LocalizedStringKey(item.name)).mpText(.footnote).fontWeight(isOn ? .heavy : .bold)
                            .foregroundStyle(isOn ? MPColor.actionPrimary : MPColor.textPrimary)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity, minHeight: MP.S.tapMin)
                    .contentShape(Rectangle())
                }
                .buttonStyle(MPPressStyle())
                .accessibilityLabel(Text(LocalizedStringKey(item.name)))
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityIdentifier("avatarFriend.\(item.rawValue)")
                .mpArrival(index)
            }
        }
    }

    private var portraits: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: MPSpacing.sm),
                            count: typeSize.isAccessibilitySize ? 2 : 4)
        return LazyVGrid(columns: columns, spacing: MPSpacing.md) {
            ForEach(Array(Self.portraits(of: friend).enumerated()), id: \.element.id) { index, avatar in
                let isOn = avatar == selected
                Button { choose(avatar) } label: {
                    ProfileAvatarFace(avatar: avatar)
                        .aspectRatio(1, contentMode: .fit)
                        .overlay(RoundedRectangle(cornerRadius: MPRadius.md, style: .continuous)
                            .strokeBorder(isOn ? MPColor.actionPrimary : .clear, lineWidth: 3))
                        .mpEdge(fill: avatar.tone.soft, edge: isOn ? MPColor.actionPrimary : MPWorldTone.lav.edge,
                                radius: MPRadius.md, width: MP.E.widthLG)
                        .mpPose(on: taps[avatar.id, default: 0], seconds: MP.M.HopBeat.total,
                                anchor: .bottom, pose: MPMoment.hop(at:))
                }
                .buttonStyle(MPPressStyle())
                .accessibilityLabel(Text(LocalizedStringKey(avatar.name)))
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityIdentifier("avatarPortrait.\(index)")
            }
        }
        .padding(.bottom, MP.E.widthLG)
    }

    private static func portraits(of friend: WorldFriend) -> [ProfileAvatar] {
        ProfileAvatar.all.filter { $0.character.rawValue == friend.rawValue }
    }

    // MARK: - İşler

    private func choose(_ item: WorldFriend) {
        guard item != friend, flight == nil else { return }
        // Kayıtlı resim bu arkadaşınsa onunla gelir, değilse portresiyle.
        show(saved.flatMap { $0.character.rawValue == item.rawValue ? $0 : nil } ?? Self.portraits(of: item)[0])
        taps[item.rawValue, default: 0] += 1
    }

    private func choose(_ avatar: ProfileAvatar) {
        guard avatar != selected, flight == nil else { return }
        show(avatar)
        taps[avatar.id, default: 0] += 1
    }

    private func show(_ avatar: ProfileAvatar) {
        MPHaptics.selection()
        previous = selected
        // Arkadaşın dönüşü sahnenin içinde canlanır; burada `withAnimation` olsa
        // tuvaldeki iki resim de birbirine solarak karışırdı.
        selected = avatar
        flips += 1
    }

    private func save() {
        guard flight == nil else { return }
        var look = HeroLookStore().look(for: profile.id) ?? .standard
        look.avatar = selected.id
        let card = ProfileFlight.shared.card
        guard !still, easel != .zero, card != .zero else {
            HeroLookStore().save(look, for: profile.id)
            landed()
            close()
            return
        }
        app.avatarInFlight = true
        HeroLookStore().save(look, for: profile.id)
        flight = (easel, card)
        MPSound.play(.page)
        withAnimation(MP.M.easeOut) { shown = false }
        Task { @MainActor in
            // Bir kare sonra: uçan resim yerinde kurulsun, saat sonra başlasın.
            try? await Task.sleep(for: .milliseconds(20))
            flown = 1
            try? await Task.sleep(for: .seconds(MP.M.ProfileBeat.land))
            landed()
            try? await Task.sleep(for: .seconds(MP.M.ProfileBeat.flightTotal - MP.M.ProfileBeat.land))
            onClose()
        }
    }

    private func landed() {
        MPHaptics.success()
        app.showToast("Profilin yenilendi", symbol: "sparkles")
    }

    private func close() {
        guard flight == nil else { return }
        withAnimation(MP.M.gated(MP.M.easeOut)) { shown = false }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 180))
            onClose()
        }
    }
}

// MARK: - Sahne

/// Tepede arkadaş ve şövale. Arkadaş değişince eskisi tepeyle sola gider, yenisi
/// sağdan gelir ve yerine oturunca kendi hareketini yapar.
private struct EaselScene: View {
    static let height: CGFloat = 144
    /// En yükseğe zıplayan arkadaş da başlığın altında kalır.
    private static let friendScale: CGFloat = 356
    private static let friendX: CGFloat = -60
    private static let easelX: CGFloat = 59
    private static let canvas: CGFloat = 90
    /// Tuvalin altının tepeden yüksekliği.
    private static let ledge: CGFloat = 20

    let friend: WorldFriend
    let avatar: ProfileAvatar
    let previous: ProfileAvatar
    let flips: Int
    /// Resim uçtu: tuvalin yeri boştur.
    let isEmpty: Bool
    let stage: RoomStage
    let onFrame: (CGRect) -> Void

    @State private var moves = 0

    var body: some View {
        let u = stage.unit
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in trees(context) }
            // Arkadaş şövalenin arkasından geçer, resmi kapatmaz.
            ZStack {
                figure
                    .id(friend)
                    .transition(.asymmetric(insertion: turn(0.62), removal: turn(-0.62)))
            }
            .frame(width: stage.width, height: stage.height)
            .animation(MP.M.gated(MP.M.Hill.roll), value: friend)
            Canvas { context, _ in stand(context) }
                .allowsHitTesting(false)
            canvas
                .frame(width: Self.canvas * u, height: Self.canvas * u)
                .mpGlobalFrame(onFrame)
                .position(x: easel.x, y: easel.y - (Self.ledge + Self.canvas / 2) * u)
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .accessibilityHidden(true)
        .task(id: friend) {
            try? await Task.sleep(for: .seconds(MP.M.ProfileBeat.friendMove))
            if !Task.isCancelled { moves += 1 }
        }
    }

    /// Tepenin merkezi etrafında `angle` kadar uzaktan gelir ya da oraya gider.
    private func turn(_ angle: Double) -> AnyTransition {
        .modifier(active: HillTurn(angle: angle, wheel: stage.wheel), identity: HillTurn(angle: 0, wheel: stage.wheel))
    }

    private var easel: CGPoint { stage.spot(Self.easelX) }

    /// Tam sahne boyunda: gölgesiyle birlikte tepenin merkezi etrafında döner.
    private var figure: some View {
        let height = friend.stature * Self.friendScale * stage.unit
        let foot = stage.spot(Self.friendX)
        return FriendFigure(friend: friend, height: height, move: moves)
            .contentShape(Rectangle())
            .onTapGesture {
                MPHaptics.selection()
                moves += 1
            }
            .position(x: foot.x, y: foot.y + 2 * stage.unit - height / 2)
            .frame(width: stage.width, height: stage.height)
            .background {
                Canvas { context, _ in
                    context.placed(foot.x, foot.y + 2 * stage.unit, turn: Double(Self.friendX) / 520, scaleX: stage.unit)
                        .oval(0, 0, 40, 4, MP.C.World.ground)
                }
            }
    }

    private var canvas: some View {
        MPClock(run: flips, seconds: MP.M.ProfileBeat.flipTotal) { t in
            let flip = ProfileEditMotion.flip(at: t)
            PortraitCanvas(avatar: flip.showsNew ? avatar : previous, radius: MPRadius.sm)
                .scaleEffect(x: flip.width, y: 1)
                .rotationEffect(.radians(flip.turn), anchor: .bottom)
        }
        .opacity(isEmpty ? 0 : 1)
    }

    private func trees(_ context: GraphicsContext) {
        typealias W = MP.C.World
        let u = stage.unit
        for (i, item) in [(CGFloat(-122), CGFloat(0.8)), (124, 0.8)].enumerated() {
            let p = stage.spot(item.0)
            RoomArt.tree(context.placed(p.x, p.y + 2 * u, turn: Double(item.0) / 520, scaleX: item.1 * u),
                         leaf: W.leaves[i], trunk: W.trunk)
        }
    }

    /// Şövale: üç ayak ve tuvalin oturduğu raf.
    private func stand(_ context: GraphicsContext) {
        typealias W = MP.C.World
        let c = context.placed(easel.x, easel.y, scaleX: stage.unit)
        let top = -(Self.ledge + Self.canvas + 10)
        c.line([(0, top), (0, 2)], W.trunk, 5)
        c.line([(-7, top), (-34, 6)], W.trunk, 5)
        c.line([(7, top), (34, 6)], W.trunk, 5)
        c.box(-Self.canvas / 2 - 6, -Self.ledge, Self.canvas + 12, 7, 3, W.trunk)
    }
}

private struct HillTurn: ViewModifier {
    let angle: Double
    let wheel: UnitPoint
    func body(content: Content) -> some View { content.rotationEffect(.radians(angle), anchor: wheel) }
}

/// Beyaz kenarlı tuval; çerçevesini doldurur.
private struct PortraitCanvas: View {
    let avatar: ProfileAvatar
    let radius: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        Image(avatar.asset)
            .resizable()
            .aspectRatio(1, contentMode: .fit)
            .background(avatar.tone.soft)
            .clipShape(shape)
            .overlay(shape.strokeBorder(MP.C.introPaper, lineWidth: 5))
    }
}

// MARK: - Uçuş

/// Tuval şövaleden kalkar, yolda yuvarlaklaşır, Profil'deki yerine konar.
private struct FlyingPortrait: View {
    let avatar: ProfileAvatar
    let from: CGRect
    let to: CGRect
    let run: Int

    var body: some View {
        GeometryReader { geo in
            let origin = geo.frame(in: .global).origin
            MPClock(run: run, seconds: MP.M.ProfileBeat.flightTotal, waits: true) { t in
                let f = ProfileEditMotion.flight(at: t)
                let way = CGFloat(f.way)
                let side = from.width + (to.width - from.width) * way
                PortraitCanvas(avatar: avatar, radius: MPRadius.sm + (side / 2 - MPRadius.sm) * way)
                    .frame(width: side, height: side)
                    .scaleEffect(x: 1 + f.squash, y: 1 - f.squash)
                    .rotationEffect(.radians(-0.35 * f.arc))
                    .position(x: from.midX + (to.midX - from.midX) * way - origin.x,
                              y: from.midY + (to.midY - from.midY) * way - 60 * CGFloat(f.arc) - origin.y)
            }
            if run > 0 {
                LandingPaper()
                    .position(x: to.midX - origin.x, y: to.midY - origin.y)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Resim yerine konunca fırlayan birkaç kâğıt.
private struct LandingPaper: View {
    @State private var landed = false

    var body: some View {
        ZStack {
            if landed { PaperBurst().scaleEffect(0.4) }
        }
        .task {
            try? await Task.sleep(for: .seconds(MP.M.ProfileBeat.land))
            if !Task.isCancelled { landed = true }
        }
    }
}
