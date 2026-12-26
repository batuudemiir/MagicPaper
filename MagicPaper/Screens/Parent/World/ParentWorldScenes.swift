import SwiftUI

// Ana ebeveyn sayfalarının tepeleri: haftanın sokağı, çocukların evleri, uyku
// saatinin göğü. Ölçüler `RoomStage`, hesaplar `RoomMotion`.

// MARK: - Haftanın sokağı

/// "Büyükler için"in tepesi: okunan gün ev, okunmayan gün ağaç; her pencere
/// `WeekStreet.minutesPerWindow` dakika. Eve dokununca o günün süresi çıkar.
struct WeekStreetScene: View {
    static let height: CGFloat = 122
    static let apron: CGFloat = 26
    private static let gap: CGFloat = 37
    private static let days = ["Pt", "Sa", "Ça", "Pe", "Cu", "Ct", "Pz"]

    let minutes: [Int]
    let today: Int
    let spoken: String
    let stage: RoomStage

    @State private var run = 0
    @State private var before: WeekStreet?
    @State private var chosen: Int?

    var body: some View {
        let street = WeekStreet(minutes: minutes)
        ZStack(alignment: .topLeading) {
            MPClock(run: run, seconds: MP.M.StreetBeat.total, waits: true) { t in
                Canvas { context, _ in draw(street, at: t, in: context) }
            }
            ForEach(0..<7, id: \.self) { day in label(day) }
            if let chosen { bubble(chosen, street) }
        }
        .frame(width: stage.width, height: stage.height)
        .contentShape(Rectangle())
        .onTapGesture { point in choose(at: point) }
        .onAppear { if run == 0 { run = 1 } }
        .onChange(of: minutes) { old, _ in
            before = WeekStreet(minutes: old)
            chosen = nil
            run += 1
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Bu haftanın günlük okuma süresi")
        .accessibilityValue(spoken)
        .accessibilityIdentifier("weekStreet")
    }

    private func spot(_ day: Int) -> CGPoint { stage.spot(CGFloat(day - 3) * Self.gap) }

    private func draw(_ street: WeekStreet, at t: Double, in context: GraphicsContext) {
        let sink = before == nil ? 0 : MP.M.StreetBeat.sink
        // Çocuk değişince eski sokak yere iner, yenisi çıkar.
        if let before, t < sink {
            for day in 0..<7 { place(before, day, rise: 1 - t / sink, light: { _ in 1 }, in: context) }
            return
        }
        let q = t - sink
        for day in 0..<7 {
            place(street, day, rise: WeekStreet.rise(day: day, at: q),
                  light: { WeekStreet.light(day: day, window: $0, at: q) }, in: context)
        }
    }

    private func place(_ street: WeekStreet, _ day: Int, rise: Double, light: (Int) -> Double, in context: GraphicsContext) {
        guard rise > 0.01 else { return }
        let p = spot(day)
        let lean = Double(day - 3) * 0.06
        let c = context.placed(p.x, p.y + 1, turn: lean, scaleX: stage.unit, scaleY: stage.unit * CGFloat(rise))
        let floors = street.windows(day: day)
        if floors == 0 {
            RoomArt.tree(c.placed(0, 0, scaleX: 0.8), leaf: MP.C.Room.treesNight[day % 2], trunk: MP.C.Room.trunkNight)
        } else {
            RoomArt.dayHouse(c, floors: floors, color: MP.C.Room.houses[day], roof: MP.C.Room.roofs[day % 4], light: light)
        }
    }

    private func label(_ day: Int) -> some View {
        Text(verbatim: Self.days[day])
            .mpText(.footnote)
            .foregroundStyle(day == today ? MP.C.Room.white : MPColor.textSecondary)
            .padding(.horizontal, MPSpacing.xs)
            .background { if day == today { Capsule().fill(MP.C.Room.accent) } }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .fixedSize()
            // Yedi harf yan yana sığsın diye sınırlı; büyük yazıda aynı bilgi altta cümleyle.
            .accessibilityIdentifier("roomScene.label")
            .position(x: spot(day).x, y: spot(day).y + 14 * stage.unit)
    }

    private func bubble(_ day: Int, _ street: WeekStreet) -> some View {
        let floors = CGFloat(street.windows(day: day))
        let top = floors == 0 ? 46 : 22 + floors * 13
        return Text("\(minutes.indices.contains(day) ? minutes[day] : 0) dk")
            .mpText(.footnote).fontWeight(.heavy)
            .monospacedDigit()
            .foregroundStyle(MP.C.Room.ink)
            .padding(.horizontal, MPSpacing.sm)
            .padding(.vertical, MPSpacing.xxs)
            .background(MP.C.Room.white, in: Capsule())
            .fixedSize()
            .position(x: spot(day).x, y: max(12 * stage.unit, spot(day).y - (top + 14) * stage.unit))
            .transition(.scale(scale: 0.4).combined(with: .opacity))
            .id(day)
    }

    private func choose(at point: CGPoint) {
        let day = Int(((point.x - stage.middle) / (Self.gap * stage.unit) + 3).rounded())
        guard (0..<7).contains(day) else { return }
        MPHaptics.selection()
        withAnimation(MP.M.gated(MP.M.Hill.jelly)) { chosen = chosen == day ? nil : day }
    }
}

// MARK: - Çocukların evleri

/// Bir çocuğun evi: kendi renginde, yuvarlak penceresinde yüzü ya da harfi.
struct ChildHouse: View {
    let name: String
    let wall: Color
    var roof = MP.C.Room.roofs[1]
    let avatarID: String?
    let unit: CGFloat

    static let width: CGFloat = 74
    static let height: CGFloat = 84

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                RoomArt.childHouse(context.placed(Self.width / 2 * unit, (Self.height - 4) * unit, scaleX: unit), wall: wall, roof: roof)
            }
            Group {
                if ProfileAvatar.named(avatarID) != nil {
                    ProfilePhoto(avatarID: avatarID, size: 36 * unit)
                } else {
                    Text(verbatim: String(name.trimmingCharacters(in: .whitespaces).prefix(1)).uppercased(with: Locale(identifier: "tr_TR")))
                        .mpText(.section)
                        .foregroundStyle(MP.C.Room.accent)
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                        .accessibilityIdentifier("roomScene.label")
                }
            }
            .position(x: Self.width / 2 * unit, y: (Self.height - 31) * unit)
        }
        .frame(width: Self.width * unit, height: Self.height * unit)
        .accessibilityHidden(true)
    }
}

/// Çocuk sayfasının ve "Profili düzenle"nin tepesi: çocuğun evi, yanında adının
/// tabelası. Renk değişince boya çatıdan aşağı akar, yaş büyüdükçe eve bir sıra
/// pencere eklenir, ad tabelaya harf harf yazılır.
struct ChildHouseScene: View {
    static let height: CGFloat = 126

    let name: String
    /// `MP.C.avatarAccents` sırası.
    let colorIndex: Int
    let ageRange: MPAgeRange
    let avatarID: String?
    let stage: RoomStage
    /// Artınca ev bir kez zıplar.
    var cheers = 0

    @State private var tapped = 0
    @State private var paint = ProfileEditMotion.Change(from: 0, to: 0)
    @State private var floors = ProfileEditMotion.Change(from: 0, to: 0)
    @State private var ready = false

    /// Yalnız solda: sağ taraf ad tabelasının, uzun ad oraya kadar uzanır.
    private static let trees: [(CGFloat, CGFloat)] = [(-118, 1), (-90, 0.65)]
    private static let width: CGFloat = 100
    private var story: Int { MPAgeRange.allCases.firstIndex(of: ageRange) ?? 0 }

    var body: some View {
        let u = stage.unit
        let foot = stage.spot(0)
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                for (i, spot) in Self.trees.enumerated() {
                    let q = stage.spot(spot.0)
                    RoomArt.tree(context.placed(q.x, q.y + 2, turn: Double(spot.0) / 520, scaleX: spot.1 * u),
                                 leaf: MP.C.World.leaves[i], trunk: MP.C.World.trunk)
                }
                context.placed(foot.x, foot.y + 1, scaleX: u).oval(0, 1, 44, 4, MP.C.World.ground)
            }
            house
                .frame(width: Self.width * u, height: Self.height * u)
                .mpPose(on: cheers + tapped, seconds: MP.M.HopBeat.total, anchor: .bottom, pose: MPMoment.hop(at:))
                .position(x: foot.x, y: foot.y - (Self.height / 2 - 3) * u)
                .onTapGesture {
                    MPHaptics.selection()
                    tapped += 1
                }
            sign
        }
        .accessibilityHidden(true)
        .onAppear {
            guard !ready else { return }
            ready = true
            paint = .init(from: colorIndex, to: colorIndex)
            floors = .init(from: story, to: story)
        }
        .onChange(of: colorIndex) { old, new in paint = paint.next(from: old, to: new) }
        .onChange(of: story) { old, new in floors = floors.next(from: old, to: new) }
    }

    /// İlk karede `onAppear` henüz çalışmamış olabilir; o zaman doğrudan değerler.
    private var house: some View {
        let u = stage.unit
        let paint = ready ? paint : .init(from: colorIndex, to: colorIndex)
        let floors = ready ? floors : .init(from: story, to: story)
        return MPClock(run: floors.run, seconds: MP.M.ProfileBeat.grow) { g in
            let level = ProfileEditMotion.level(floors, at: g)
            ZStack(alignment: .topLeading) {
                MPClock(run: paint.run, seconds: MP.M.ProfileBeat.paint) { p in
                    Canvas { context, _ in
                        RoomArt.growingHouse(context.placed(Self.width / 2 * u, (Self.height - 3) * u, scaleX: u),
                                             level: level, wall: Self.color(paint.to), under: Self.color(paint.from),
                                             paint: ProfileEditMotion.paint(at: p))
                    }
                }
                face
                    .position(x: Self.width / 2 * u,
                              y: (Self.height - 3 - RoomArt.houseWall(level) - 5) * u)
            }
        }
    }

    @ViewBuilder
    private var face: some View {
        if ProfileAvatar.named(avatarID) != nil {
            ProfilePhoto(avatarID: avatarID, size: 32 * stage.unit)
        } else {
            Text(verbatim: String(name.trimmingCharacters(in: .whitespaces).prefix(1)).uppercased(with: Locale(identifier: "tr_TR")))
                .mpText(.section)
                .foregroundStyle(MP.C.Room.accent)
                .dynamicTypeSize(.large)
                .accessibilityIdentifier("roomScene.label")
        }
    }

    /// Adın tabelası. Yazdıkça her harf yerine zıplar; uzun ad küçülür, taşmaz.
    private var sign: some View {
        let u = stage.unit
        let foot = stage.spot(88)
        let lines = ProfileEditMotion.signLines(name.trimmingCharacters(in: .whitespaces))
        return VStack(spacing: 0) {
            VStack(spacing: 0) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    HStack(spacing: 0) {
                        ForEach(Array(line.enumerated()), id: \.offset) { _, letter in
                            Text(verbatim: letter == " " ? "\u{00A0}" : String(letter))
                                .transition(.scale(scale: 0.1, anchor: .bottom).combined(with: .opacity))
                        }
                    }
                }
            }
            .animation(MP.M.gated(MP.M.Hill.jelly), value: name.count)
            .mpText(.cardTitle)
            .foregroundStyle(MP.C.Room.ink)
            .lineLimit(1)
            .fixedSize()
            .dynamicTypeSize(.large)
            .accessibilityIdentifier("roomScene.label")
            .padding(.horizontal, MPSpacing.sm)
            .frame(minWidth: 40 * u, minHeight: 26 * u)
            .mpKidSurface(MP.C.Room.light, edge: MP.C.Room.wood, radius: MPRadius.sm)
            // Alt kenar küçülmeden önce: tabela direğinden ayrılmasın.
            .padding(.bottom, MP.E.widthLG)
            .scaleEffect(ProfileEditMotion.signScale(letters: lines.map(\.count).max() ?? 0), anchor: .bottom)
            Rectangle().fill(MP.C.Room.wood).frame(width: 5 * u, height: 26 * u)
        }
        .fixedSize()
        .rotationEffect(.radians(88 / 520), anchor: .bottom)
        .frame(width: 0, height: 0, alignment: .bottom)
        .position(x: foot.x, y: foot.y + 2 * u)
    }

    private static func color(_ index: Int) -> Color {
        let palette = MP.C.avatarAccents
        return palette[min(max(index, 0), palette.count - 1)]
    }
}

/// "Ayarlar"ın tepesi: her çocuk bir ev, yanında boş arsa. Sığmayınca yana kayar.
struct ChildHousesScene: View {
    static let height: CGFloat = 94
    static let apron: CGFloat = 34

    let children: [UserProfile]
    let stage: RoomStage
    let line: (UserProfile) -> String
    /// Yeni profil eklenemiyorsa arsa görünmez.
    let onAdd: (() -> Void)?
    let onOpen: (UserProfile) -> Void

    @State private var risen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(children.enumerated()), id: \.element.id) { index, child in
                    Button { onOpen(child) } label: {
                        item(index, title: child.name) {
                            ChildHouse(name: child.name, wall: child.mpColor, roof: MP.C.Room.roofs[index % 4],
                                       avatarID: HeroLookStore().look(for: child.id)?.avatar, unit: stage.unit)
                        }
                    }
                    .buttonStyle(MPPressStyle())
                    .accessibilityLabel(child.name)
                    .accessibilityValue(line(child))
                    .accessibilityIdentifier("childHouse.\(index)")
                }
                if let onAdd {
                    Button(action: onAdd) {
                        item(children.count, title: "Profil ekle") {
                            Canvas { context, size in
                                RoomArt.plot(context.placed(size.width / 2, size.height - 4 * stage.unit, scaleX: stage.unit))
                            }
                            .frame(width: ChildHouse.width * stage.unit, height: ChildHouse.height * stage.unit)
                        }
                    }
                    .buttonStyle(MPPressStyle())
                    .accessibilityLabel("Profil ekle")
                }
            }
            .padding(.horizontal, MPSpacing.sm)
            .frame(minWidth: stage.width)
        }
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .scrollClipDisabled()
        .frame(width: stage.width, height: stage.height)
        .onAppear { risen = true }
    }

    private func item<House: View>(_ index: Int, title: String, @ViewBuilder house: () -> House) -> some View {
        let up = risen || reduceMotion || holdsStill
        let stage = stage
        return VStack(spacing: 0) {
            house()
                .scaleEffect(x: 1, y: up ? 1 : 0.02, anchor: .bottom)
                .animation(MP.M.Hill.jelly.delay(MP.M.ArrivalBeat.delay(index + 3)), value: up)
            Text(LocalizedStringKey(title))
                .mpText(.supporting).fontWeight(.bold)
                .foregroundStyle(MPColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                // Büyük yazıda aynı profiller altta listede de durur.
                .accessibilityIdentifier("roomScene.label")
                .padding(.top, MPSpacing.xs)
        }
        .frame(width: 78 * stage.unit)
        .padding(.top, (stage.scene - ChildHouse.height + 4) * stage.unit)
        .contentShape(Rectangle())
        // Ev, kaydıkça tepenin eğimini izler.
        .visualEffect { content, proxy in
            content.offset(y: stage.drop(min(max(proxy.frame(in: .scrollView(axis: .horizontal)).midX, 0), stage.width)))
        }
    }
}

// MARK: - Uyku saati

/// "Akşam"ın tepesi: ayı sürükleyince uyku saati değişir, gök kararır,
/// evin ışıkları söner. Ayarlanabilir öğe; altındaki saat satırı aynı değeri verir.
struct BedtimeScene: View {
    static let height: CGFloat = 168

    let sky: BedtimeSky
    let isOn: Bool
    let spoken: String
    let stage: RoomStage
    let onChange: (BedtimeSky) -> Void

    @State private var held = false

    var body: some View {
        let place = BedtimeSky.position(travel: sky.travel)
        let left = stage.middle - 141 * stage.unit
        ZStack(alignment: .topLeading) {
            BedtimeHouse(light: isOn ? sky.windowLight : 1, stage: stage)
                .animation(MP.M.gated(MP.M.base), value: sky.windowLight)
                .animation(MP.M.gated(MP.M.base), value: isOn)
                .accessibilityHidden(true)
            Canvas { context, size in
                RoomArt.moon(context.placed(size.width / 2, size.height / 2, scaleX: 0.68 * stage.unit))
            }
            .frame(width: 76 * stage.unit, height: 76 * stage.unit)
            .contentShape(Circle())
            .scaleEffect(held ? 1.1 : 1)
            .opacity(isOn ? 1 : 0.35)
            .animation(MP.M.gated(MP.M.Hill.jelly), value: held)
            .position(x: left + CGFloat(place.x) * stage.unit, y: stage.crest - CGFloat(place.up) * stage.unit)
            .animation(MP.M.gated(MP.M.easeOut), value: sky)
            .mpGesture(DragGesture(minimumDistance: 2, coordinateSpace: .named("bedtime")).onChanged { drag in
                held = true
                let next = BedtimeSky.snapped(x: Double((drag.location.x - left) / stage.unit))
                guard next != sky else { return }
                MPHaptics.selection()
                onChange(next)
            }) { held = false }
            .allowsHitTesting(isOn)
            .accessibilityElement()
            .accessibilityLabel("Uyku saati")
            .accessibilityValue(spoken)
            .accessibilityHidden(!isOn)
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: onChange(sky.stepped(1))
                case .decrement: onChange(sky.stepped(-1))
                @unknown default: break
                }
            }
        }
        .coordinateSpace(.named("bedtime"))
    }
}

/// Işığı yumuşakça söner: `light` akar.
private struct BedtimeHouse: View, Animatable {
    var light: Double
    let stage: RoomStage

    var animatableData: Double {
        get { light }
        set { light = newValue }
    }

    var body: some View {
        Canvas { context, _ in
            for (i, spot) in [CGFloat(-108), 104].enumerated() {
                let q = stage.spot(spot)
                RoomArt.tree(context.placed(q.x, q.y + 2, scaleX: stage.unit * (i == 0 ? 1 : 0.8)),
                             leaf: MP.C.Room.treesNight[i], trunk: MP.C.Room.trunkNight)
            }
            let p = stage.spot(0)
            RoomArt.sleepyHouse(context.placed(p.x, p.y - 2 * stage.unit, scaleX: stage.unit), light: light)
        }
    }
}

/// Günlük süre mumu: dakika arttıkça uzar, sınır yokken söner.
struct ReadingCandle: View {
    let minutes: Int
    let isOn: Bool
    static let size = CGSize(width: 64, height: 112)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill

    var body: some View {
        TimelineView(.animation(minimumInterval: MP.M.RagiBeat.frame, paused: reduceMotion || holdsStill || !isOn)) { timeline in
            CandleDrawing(wax: CandleMotion.height(minutes: minutes), burning: isOn ? 1 : 0,
                          time: reduceMotion || holdsStill ? 0 : timeline.date.timeIntervalSinceReferenceDate)
                .animation(MP.M.gated(MP.M.Hill.settle), value: minutes)
                .animation(MP.M.gated(MP.M.base), value: isOn)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .accessibilityHidden(true)
    }
}

private struct CandleDrawing: View, Animatable {
    var wax: Double
    var burning: Double
    let time: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(wax, burning) }
        set { wax = newValue.first; burning = newValue.second }
    }

    var body: some View {
        Canvas { context, size in
            RoomArt.candle(context.placed(size.width / 2, size.height), height: CGFloat(wax), burning: burning, time: time)
        }
    }
}
