import SwiftUI

/// Tepenin beş arkadaşı, tam boy (`companion_portrait_*_v4`). Sıra "Kim gelsin?"
/// çarkının sırası. Ragi ile aynı karede durmazlar (AGENTS.md, Ragi kuralı).
enum WorldFriend: String, CaseIterable, Identifiable {
    case tarcin, yildiz, bogurtlen, kestane, simit

    var id: String { rawValue }

    init?(companionID: String?) {
        guard let companionID, let match = Self.allCases.first(where: { $0.companionID == companionID }) else { return nil }
        self = match
    }

    var companionID: String {
        switch self {
        case .tarcin: "companion_fox_pilot_001"
        case .yildiz: "companion_owl_pilot_001"
        case .bogurtlen: "companion_bear_001"
        case .kestane: "companion_hedgehog_pilot_001"
        case .simit: "companion_city_cat_001"
        }
    }

    var name: String {
        switch self {
        case .tarcin: "Tarçın"
        case .yildiz: "Yıldız"
        case .bogurtlen: "Böğürtlen"
        case .kestane: "Kestane"
        case .simit: "Simit"
        }
    }

    /// Bu arkadaş öndeyken göğün rengi; kitabının kapağı da bu renktir.
    var color: Color {
        switch self {
        case .tarcin: MP.C.World.foxSky
        case .yildiz: MP.C.World.owlSky
        case .bogurtlen: MP.C.World.bearSky
        case .kestane: MP.C.World.hedgehogSky
        case .simit: MP.C.World.catSky
        }
    }

    var assetName: String { "companion_portrait_\(rawValue)_v4" }

    /// Tepedeki boyu, ekran yüksekliğine oran.
    var stature: CGFloat {
        switch self {
        case .tarcin, .simit: 0.302
        case .yildiz: 0.32
        case .bogurtlen: 0.309
        case .kestane: 0.271
        }
    }

    /// Resmin içindeki dolu alan (kenarlardaki boşluk hariç) ve resmin en-boy oranı.
    var art: (box: CGRect, aspect: CGFloat) {
        switch self {
        case .tarcin: (CGRect(x: 0.150, y: 0.013, width: 0.662, height: 0.963), 1.4993)
        case .yildiz: (CGRect(x: 0.233, y: 0.047, width: 0.544, height: 0.900), 1.0940)
        case .bogurtlen: (CGRect(x: 0.150, y: 0.021, width: 0.704, height: 0.939), 1.0940)
        case .kestane: (CGRect(x: 0.203, y: 0.064, width: 0.567, height: 0.868), 1.4993)
        case .simit: (CGRect(x: 0.211, y: 0.026, width: 0.641, height: 0.943), 1.4993)
        }
    }
}

/// Kukla bilgisi: resmin genişlik ve yüksekliğine oran, yarıçaplar genişliğe oran.
/// Yeni çizim gelince yalnızca bu tablo değişir.
struct FriendRig {
    typealias Bone = (px: CGFloat, py: CGFloat, cx: CGFloat, cy: CGFloat, r: CGFloat)
    typealias Eye = (x: CGFloat, y: CGFloat, rx: CGFloat, ry: CGFloat)
    let head: Bone
    let tail: Bone
    let eyes: (Eye, Eye)

    static func of(_ friend: WorldFriend) -> FriendRig {
        switch friend {
        case .tarcin:
            FriendRig(head: (0.627, 0.456, 0.647, 0.244, 0.199), tail: (0.362, 0.514, 0.217, 0.688, 0.172),
                      eyes: ((0.647, 0.297, 0.036, 0.048), (0.740, 0.264, 0.030, 0.043)))
        case .yildiz:
            FriendRig(head: (0.533, 0.470, 0.543, 0.227, 0.272), tail: (0.451, 0.461, 0.342, 0.677, 0.185),
                      eyes: ((0.527, 0.285, 0.054, 0.054), (0.663, 0.231, 0.044, 0.049)))
        case .bogurtlen:
            FriendRig(head: (0.432, 0.491, 0.418, 0.256, 0.296), tail: (0, 0, 0, 0, 0),
                      eyes: ((0.295, 0.242, 0.042, 0.047), (0.418, 0.270, 0.042, 0.047)))
        case .kestane:
            FriendRig(head: (0.578, 0.603, 0.623, 0.394, 0.170), tail: (0, 0, 0, 0, 0),
                      eyes: ((0.572, 0.429, 0.043, 0.056), (0.694, 0.364, 0.031, 0.052)))
        case .simit:
            FriendRig(head: (0.634, 0.498, 0.672, 0.328, 0.192), tail: (0.301, 0.422, 0.339, 0.168, 0.167),
                      eyes: ((0.637, 0.361, 0.045, 0.052), (0.733, 0.295, 0.032, 0.047)))
        }
    }
}

/// Bir andaki duruş. Yükseklik boya oran, açılar radyan.
struct FriendPose: Equatable {
    var lift = 0.0
    var stretch = 0.0
    var lean = 0.0
    var spin = 0.0
    var head = 0.0
    var tail = 0.0
}

/// Arkadaşların huyu: saf hesap, zamandan duruşa. Test edilir.
enum FriendMotion {
    /// Huyun süresi; bundan sonra yalnızca sakin duruş kalır.
    static let length = 2.6
    /// Böğürtlen'in yere indiği an: sahne bu anda hafifçe sarsılır.
    static let bearLanding = 0.52

    /// Durup beklerken: baş ve kuyruk yavaşça oynar.
    static func rest(_ friend: WorldFriend, t: Double) -> FriendPose {
        var p = FriendPose()
        switch friend {
        case .tarcin: p.tail = 0.16 * sin(t * 5.2); p.head = 0.03 * sin(t * 2.1)
        case .yildiz: p.tail = 0.05 * sin(t * 2); p.head = 0.13 * sin(t * 1.15)
        case .bogurtlen: p.head = 0.05 * sin(t * 1.4); p.stretch = 0.012 * sin(t * 2)
        case .kestane: p.head = 0.035 * sin(t * 1.9); p.stretch = 0.008 * sin(t * 2.6)
        case .simit: p.tail = 0.15 * sin(t * 2.4); p.head = 0.04 * sin(t * 1.6)
        }
        return p
    }

    /// Öne gelince ya da dokununca oynadığı kendi hareketi. `z` hareketin başından saniye.
    static func move(_ friend: WorldFriend, z: Double) -> FriendPose {
        guard z > 0, z < length else { return FriendPose() }
        var p = FriendPose()
        switch friend {
        case .tarcin:
            // Kokuyu aldı: arka arkaya iki zıplama, kuyruk peşinden gelir.
            p = leap(z, height: 0.26, crouch: 0.1, air: 0.42)
            p = p + leap(z - 0.62, height: 0.15, crouch: 0.05, air: 0.32)
            p.tail = wobble(z, 0.4, 16, 2.6)
        case .yildiz:
            // Kanat çırpıp havalanır, süzülerek iner.
            let g = z < 1.25 ? arc(z / 1.25) : 0
            p.lift = 0.29 * g
            p.tail = -g * (0.35 + 0.35 * sin(z * 26))
            p.lean = 0.07 * sin(z * 6) * g
            p.stretch = squash(z - 1.25, 0.16)
        case .bogurtlen:
            // Ağır bir zıplama; inince yer sarsılır.
            p = leap(z, height: 0.17, crouch: 0.16, air: bearLanding - 0.16)
        case .kestane:
            // Top olur, bir tur yuvarlanır, açılır.
            if z < 0.8 {
                let u = z / 0.8
                p.spin = ease(u) * 2 * .pi
                p.lift = 0.21 * arc(u)
                p.stretch = -0.12 * arc(u)
            } else {
                p.stretch = squash(z - 0.8, 0.22)
                p.head = wobble(z - 0.8, 0.12, 20, 5)
            }
        case .simit:
            // Pusar, kuyruğunu diker, fırlar.
            p = leap(z, height: 0.27, crouch: 0.24, air: 0.44)
            p.tail = wobble(z - 0.2, 0.35, 12, 3)
        }
        return p
    }

    /// Göz kırpma: 1 açık, 0,1 kapalı.
    static func eye(t: Double, seed: Double) -> Double {
        let every = 3.3 + seed * 1.4
        let phase = (t + seed * every).truncatingRemainder(dividingBy: every)
        guard phase >= 0, phase < 0.18 else { return 1 }
        return 1 - 0.9 * sin(.pi * phase / 0.18)
    }

    /// Uykulu gözün açıklığı. Göz tam kapatılmaz: çizimi sıkıştırmak burnu ve
    /// kaşı da çekip lekeye çeviriyordu (23 Aralık 2026, simülatörde görüldü).
    static func drowsyEye(_ sleepy: Double) -> Double { 1 - 0.28 * min(max(sleepy, 0), 1) }

    static func arc(_ u: Double) -> Double { 4 * u * (1 - u) }
    static func ease(_ u: Double) -> Double { u * u * (3 - 2 * u) }

    static func wobble(_ q: Double, _ amount: Double, _ speed: Double, _ decay: Double) -> Double {
        q > 0 ? amount * sin(q * speed) * exp(-q * decay) : 0
    }

    static func squash(_ q: Double, _ amount: Double) -> Double {
        q > 0 ? -amount * exp(-q * 8) * sin(q * 22 + 0.6) : 0
    }

    static func leap(_ z: Double, height: Double, crouch: Double, air: Double) -> FriendPose {
        var p = FriendPose()
        guard z > 0 else { return p }
        if z < crouch {
            p.stretch = -0.16 * sin(.pi / 2 * z / crouch)
        } else if z < crouch + air {
            let u = (z - crouch) / air
            p.lift = height * arc(u)
            p.stretch = 0.12 * abs(1 - 2 * u)
        } else {
            p.stretch = squash(z - crouch - air, 0.22)
        }
        return p
    }
}

extension FriendPose {
    static func + (a: FriendPose, b: FriendPose) -> FriendPose {
        FriendPose(lift: a.lift + b.lift, stretch: a.stretch + b.stretch, lean: a.lean + b.lean,
                   spin: a.spin + b.spin, head: a.head + b.head, tail: a.tail + b.tail)
    }
}

/// Tam boy arkadaş. Çerçevesi yalnızca çizimin dolu alanı: alt kenarı ayağıdır.
struct FriendFigure: View {
    let friend: WorldFriend
    let height: CGFloat
    /// Artınca arkadaş kendi hareketini bir kez oynar.
    var move = 0
    /// 0 uyanık, 1 uykulu: göz süzülür, baş düşer, hareket yavaşlar.
    var sleepy: CGFloat = 0
    var lively = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @State private var start = Date()
    @State private var moveStart: Date?

    private var moves: Bool {
        lively && !reduceMotion && !holdsStill && !ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    /// Dolu alanın genişliği (`height` için).
    static func width(of friend: WorldFriend, height: CGFloat) -> CGFloat {
        let art = friend.art
        return height * art.aspect * art.box.width / art.box.height
    }

    var body: some View {
        Group {
            if moves {
                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSince(start)
                    let z = moveStart.map { timeline.date.timeIntervalSince($0) } ?? -1
                    let calm = 1 - Double(sleepy) * 0.75
                    let rest = FriendMotion.rest(friend, t: t * calm)
                    drawing(rest + FriendMotion.move(friend, z: z),
                            open: FriendMotion.eye(t: t, seed: Double(friend.stature) * 3))
                }
            } else {
                drawing(FriendPose(), open: 1)
            }
        }
        .onChange(of: move) { _, _ in moveStart = Date() }
        .accessibilityHidden(true)
    }

    private func drawing(_ pose: FriendPose, open: Double) -> some View {
        let art = friend.art
        let full = CGSize(width: height / art.box.height * art.aspect, height: height / art.box.height)
        let width = full.width * art.box.width
        return Image(decorative: friend.assetName)
            .resizable()
            .frame(width: full.width, height: full.height)
            .modifier(FriendBonesEffect(rig: FriendRig.of(friend), head: pose.head + Double(sleepy) * 0.16,
                                        tail: pose.tail, open: open * FriendMotion.drowsyEye(Double(sleepy))))
            .offset(x: -art.box.minX * full.width, y: -art.box.minY * full.height)
            .frame(width: width, height: height, alignment: .topLeading)
            .rotationEffect(.radians(pose.spin))
            .scaleEffect(x: 1 - pose.stretch * 0.7, y: 1 + pose.stretch, anchor: .bottom)
            .rotationEffect(.radians(pose.lean), anchor: .bottom)
            .offset(y: -pose.lift * height)
    }
}

private struct FriendBonesEffect: ViewModifier {
    let rig: FriendRig
    let head: Double
    let tail: Double
    let open: Double

    func body(content: Content) -> some View {
        content.visualEffect { [rig, head, tail, open] effect, proxy in
            let s = proxy.size
            return effect.distortionEffect(
                ShaderLibrary.friendBones(
                    .float3(rig.head.px * s.width, rig.head.py * s.height, CGFloat(head)),
                    .float3(rig.head.cx * s.width, rig.head.cy * s.height, rig.head.r * s.width),
                    .float3(rig.tail.px * s.width, rig.tail.py * s.height, CGFloat(tail)),
                    .float3(rig.tail.cx * s.width, rig.tail.cy * s.height, rig.tail.r * s.width),
                    .float4(rig.eyes.0.x * s.width, rig.eyes.0.y * s.height, rig.eyes.0.rx * s.width, rig.eyes.0.ry * s.height),
                    .float4(rig.eyes.1.x * s.width, rig.eyes.1.y * s.height, rig.eyes.1.rx * s.width, rig.eyes.1.ry * s.height),
                    .float(open)),
                maxSampleOffset: CGSize(width: s.width * 0.2, height: s.height * 0.2))
        }
    }
}

#Preview("Beş arkadaş") {
    ScrollView(.horizontal) {
        HStack(alignment: .bottom) {
            ForEach(WorldFriend.allCases) { FriendFigure(friend: $0, height: 220, move: 1) }
        }
    }
}
