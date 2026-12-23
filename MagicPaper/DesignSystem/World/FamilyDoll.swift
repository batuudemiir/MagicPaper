import Foundation

// Masal ailem'in tepedeki kuklaları (karar: 23 Aralık 2026, Batuhan). Resim yok:
// her kukla aşağıdaki basit şekillerden kurulur. Saf hesap; çizimi `FamilyDollFigure`.
// Ölçü birimi kuklanın boyu: ayak (0, 0), yukarısı eksi.

/// Kuklanın rengi; karşılığı `FamilyDollFigure`'dadır.
enum DollInk: Hashable {
    case wood, outfit, outfitShade, hair, fur, furShade, belly
    case ink, white, cheek, beak, shell, shellShade, skin, water, glass, glow
}

/// Şeklin bağlı olduğu eklem.
enum DollBone: Hashable { case body, head, tail, armLeft, armRight, eye, fish }

struct DollPoint: Equatable { var x: Double, y: Double }

enum DollShape: Equatable {
    case oval(x: Double, y: Double, rx: Double, ry: Double, tilt: Double)
    /// Kapalı eğri: köşeler yumuşatılır, her noktanın iki yanındaki orta noktadan geçer.
    case blob([DollPoint])
    /// Açık çizgi: gülüş, bıyık.
    case stroke([DollPoint], width: Double)
}

struct DollPart {
    let shape: DollShape
    let ink: DollInk
    var bone: DollBone = .body
}

/// Masal ailem'den birinin kuklası: ilişkisi ve kimliğinden, hep aynı görünür.
struct FamilyDoll: Hashable {
    enum Kind: Hashable, CaseIterable {
        case sibling, friend, imaginary
        case cat, dog, rabbit, bird, fish, turtle, hamster
    }

    let kind: Kind
    /// Giysi, saç ya da tüy rengi.
    let look: Int

    static let looks = 4

    init(kind: Kind, look: Int) {
        self.kind = kind
        self.look = ((look % Self.looks) + Self.looks) % Self.looks
    }

    /// Kimlikten gelen görünüm: uygulama yeniden açılınca değişmez (`hashValue` değişirdi).
    static func look(of id: UUID) -> Int {
        withUnsafeBytes(of: id.uuid) { $0.reduce(0) { $0 + Int($1) } } % looks
    }

    /// Katalogdaki hayvan türü; bilinmeyen tür kedi çizilir.
    static func animal(kindID: String?) -> Kind {
        switch kindID {
        case "family_animal_dog": .dog
        case "family_animal_rabbit": .rabbit
        case "family_animal_bird": .bird
        case "family_animal_fish": .fish
        case "family_animal_turtle": .turtle
        case "family_animal_hamster": .hamster
        default: .cat
        }
    }

    /// Boyuna oran genişliği.
    var aspect: Double {
        switch kind {
        case .sibling, .friend: 0.74
        case .imaginary: 0.9
        case .cat, .dog, .hamster: 0.9
        case .rabbit: 0.7
        case .bird: 0.95
        case .fish: 1.04
        case .turtle: 1.5
        }
    }

    /// Yüzün ortası ve yarıçapı: yüz sırasındaki yuvarlak bunu gösterir.
    var face: (x: Double, y: Double, r: Double) {
        switch kind {
        case .sibling, .friend: (0, -0.7, 0.33)
        case .imaginary: (0, -0.46, 0.44)
        case .cat, .dog, .hamster: (0, -0.66, 0.39)
        case .rabbit: (0, -0.52, 0.46)
        case .bird: (0, -0.5, 0.5)
        case .fish: (0, -0.46, 0.5)
        case .turtle: (0.36, -0.52, 0.56)
        }
    }

    /// Eklemin döndüğü nokta.
    func pivot(_ bone: DollBone) -> DollPoint {
        switch bone {
        case .body: DollPoint(x: 0, y: 0)
        case .head:
            switch kind {
            case .turtle: DollPoint(x: 0.36, y: -0.3)
            case .rabbit: DollPoint(x: 0, y: -0.36)
            default: DollPoint(x: 0, y: -0.5)
            }
        case .tail: kind == .bird ? DollPoint(x: -0.26, y: -0.36) : DollPoint(x: -0.2, y: -0.14)
        case .armLeft: kind == .bird ? DollPoint(x: -0.26, y: -0.5) : DollPoint(x: -0.15, y: -0.44)
        case .armRight: kind == .bird ? DollPoint(x: 0.26, y: -0.5) : DollPoint(x: 0.15, y: -0.44)
        case .eye, .fish: DollPoint(x: 0, y: -0.42)
        }
    }

    // MARK: - Şekiller

    var parts: [DollPart] {
        switch kind {
        case .sibling, .friend: person
        case .imaginary: imaginary
        case .cat, .dog, .hamster: pet
        case .rabbit: rabbit
        case .bird: bird
        case .fish: fish
        case .turtle: turtle
        }
    }

    private static func oval(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ ink: DollInk,
                             _ bone: DollBone = .body, tilt: Double = 0) -> DollPart {
        DollPart(shape: .oval(x: x, y: y, rx: rx, ry: ry, tilt: tilt), ink: ink, bone: bone)
    }

    private static func blob(_ points: [(Double, Double)], _ ink: DollInk, _ bone: DollBone = .body) -> DollPart {
        DollPart(shape: .blob(points.map { DollPoint(x: $0.0, y: $0.1) }), ink: ink, bone: bone)
    }

    private static func line(_ points: [(Double, Double)], _ width: Double, _ ink: DollInk = .ink,
                             _ bone: DollBone = .head) -> DollPart {
        DollPart(shape: .stroke(points.map { DollPoint(x: $0.0, y: $0.1) }, width: width), ink: ink, bone: bone)
    }

    /// Göz, yanak ve gülüş; hepsinin yüzü aynı elden çıkmış gibi.
    private static func features(y: Double, gap: Double, size: Double, smile: Bool = true, cheeks: Bool = true) -> [DollPart] {
        var parts: [DollPart] = []
        for side in [-1.0, 1.0] {
            parts.append(oval(side * gap, y, size, size * 1.3, .ink, .eye))
            parts.append(oval(side * gap + size * 0.3, y - size * 0.45, size * 0.34, size * 0.38, .white, .eye))
            if cheeks { parts.append(oval(side * gap * 1.55, y + size * 2.3, size * 1.15, size * 0.75, .cheek, .head)) }
        }
        if smile {
            let m = y + size * 2.3
            parts.append(line([(-size * 1.3, m), (0, m + size * 1.5), (size * 1.3, m)], size * 0.5))
        }
        return parts
    }

    /// Ahşap kukla: kardeş atkılı ve küçük, arkadaş çantalı. Baş dört türlü.
    private var person: [DollPart] {
        var p: [DollPart] = []
        // Arkadaki saç.
        if look == 1 { p += [Self.oval(-0.2, -0.78, 0.1, 0.1, .hair, .head), Self.oval(0.2, -0.78, 0.1, 0.1, .hair, .head)] }
        if look == 3 { p.append(Self.oval(0, -0.68, 0.255, 0.25, .hair, .head)) }
        p += [Self.oval(-0.11, -0.03, 0.09, 0.045, .ink), Self.oval(0.11, -0.03, 0.09, 0.045, .ink)]
        p.append(Self.blob([(-0.15, -0.52), (0.15, -0.52), (0.27, -0.06), (0.2, -0.02), (-0.2, -0.02), (-0.27, -0.06)], .outfit))
        if kind == .sibling {
            p += [Self.oval(0, -0.21, 0.185, 0.028, .white), Self.oval(0, -0.12, 0.205, 0.028, .white)]
        } else {
            p += [Self.oval(0, -0.17, 0.11, 0.09, .outfitShade), Self.oval(0, -0.21, 0.035, 0.018, .white)]
        }
        // El sallayan kol başın önünden geçer.
        if kind == .sibling { p += arm(-1) + arm(1) } else { p += arm(-1) }
        p.append(Self.oval(0, -0.7, 0.225, 0.215, .wood, .head))
        switch look {
        case 0:
            // Ponponlu bere.
            p.append(Self.blob([(-0.27, -0.75), (-0.22, -1.0), (0.22, -1.0), (0.27, -0.75), (0, -0.82)], .hair, .head))
            p.append(Self.oval(0, -0.815, 0.235, 0.042, .white, .head))
            p.append(Self.oval(0, -0.95, 0.055, 0.055, .white, .head))
        case 1:
            p.append(Self.blob([(-0.25, -0.7), (-0.2, -0.98), (0.2, -0.98), (0.25, -0.7), (0.08, -0.84), (-0.08, -0.84)], .hair, .head))
        case 2:
            // Kıvırcık.
            for (x, y) in [(-0.2, -0.78), (-0.13, -0.88), (0, -0.92), (0.13, -0.88), (0.2, -0.78)] {
                p.append(Self.oval(x, y, 0.085, 0.08, .hair, .head))
            }
        default:
            p.append(Self.blob([(-0.27, -0.66), (-0.24, -0.98), (0.24, -0.98), (0.27, -0.66), (0.16, -0.8), (-0.05, -0.78)], .hair, .head))
        }
        p += Self.features(y: -0.69, gap: 0.09, size: 0.026)
        if kind == .sibling { p.append(Self.oval(0, -0.49, 0.15, 0.045, .glow)) } else { p += arm(1) }
        return p
    }

    private func arm(_ side: Double) -> [DollPart] {
        let bone: DollBone = side < 0 ? .armLeft : .armRight
        return [Self.oval(side * 0.225, -0.34, 0.055, 0.14, .outfitShade, bone, tilt: side * -0.42),
                Self.oval(side * 0.285, -0.22, 0.05, 0.05, .wood, bone)]
    }

    /// Kedi, köpek ve hamster: aynı oturan gövde, kulağı ve kuyruğu ayrı.
    private var pet: [DollPart] {
        var p: [DollPart] = []
        switch kind {
        case .cat:
            p.append(Self.line([(-0.18, -0.08), (-0.42, -0.1), (-0.4, -0.34), (-0.34, -0.42)], 0.08, .furShade, .tail))
        case .dog:
            p.append(Self.line([(-0.18, -0.12), (-0.33, -0.18), (-0.38, -0.34)], 0.085, .furShade, .tail))
        default:
            p.append(Self.oval(-0.25, -0.1, 0.05, 0.045, .furShade, .tail))
        }
        p.append(Self.blob([(-0.18, -0.52), (0.18, -0.52), (0.31, -0.08), (0.2, 0), (-0.2, 0), (-0.31, -0.08)], .fur))
        p.append(Self.oval(0, -0.18, 0.14, 0.16, .belly))
        p += [Self.oval(-0.12, -0.03, 0.075, 0.04, .furShade), Self.oval(0.12, -0.03, 0.075, 0.04, .furShade)]
        if kind == .cat {
            for side in [-1.0, 1.0] {
                p.append(Self.blob([(side * 0.05, -0.8), (side * 0.27, -1.1), (side * 0.31, -0.66)], .fur, .head))
                p.append(Self.blob([(side * 0.12, -0.82), (side * 0.245, -1.0), (side * 0.26, -0.74)], .cheek, .head))
            }
        }
        if kind == .hamster {
            for side in [-1.0, 1.0] {
                p.append(Self.oval(side * 0.19, -0.86, 0.09, 0.09, .furShade, .head))
                p.append(Self.oval(side * 0.19, -0.86, 0.05, 0.05, .cheek, .head))
            }
        }
        p.append(Self.oval(0, -0.67, kind == .hamster ? 0.31 : 0.275, 0.235, .fur, .head))
        if kind == .dog {
            for side in [-1.0, 1.0] { p.append(Self.oval(side * 0.27, -0.66, 0.085, 0.19, .furShade, .head, tilt: side * -0.2)) }
        }
        p.append(Self.oval(0, -0.585, kind == .hamster ? 0.2 : 0.125, 0.09, .belly, .head))
        p += Self.features(y: -0.7, gap: 0.115, size: 0.034, smile: false)
        p.append(Self.oval(0, -0.625, 0.034, 0.024, .ink, .head))
        p.append(Self.line([(-0.05, -0.575), (-0.02, -0.55), (0, -0.59), (0.02, -0.55), (0.05, -0.575)], 0.014))
        if kind == .cat {
            for side in [-1.0, 1.0] {
                p.append(Self.line([(side * 0.17, -0.6), (side * 0.34, -0.62)], 0.012))
                p.append(Self.line([(side * 0.17, -0.57), (side * 0.33, -0.54)], 0.012))
            }
        } else if kind == .dog {
            p.append(Self.oval(0, -0.45, 0.17, 0.04, .outfit))
            p.append(Self.oval(0, -0.4, 0.04, 0.04, .glow))
        }
        return p
    }

    private var rabbit: [DollPart] {
        var p = [Self.oval(-0.2, -0.1, 0.075, 0.07, .belly, .tail)]
        p.append(Self.blob([(-0.13, -0.38), (0.13, -0.38), (0.24, -0.06), (0.15, 0), (-0.15, 0), (-0.24, -0.06)], .fur))
        p.append(Self.oval(0, -0.14, 0.1, 0.12, .belly))
        p += [Self.oval(-0.09, -0.025, 0.075, 0.032, .furShade), Self.oval(0.09, -0.025, 0.075, 0.032, .furShade)]
        for side in [-1.0, 1.0] {
            p.append(Self.oval(side * 0.1, -0.8, 0.06, 0.2, .fur, .head, tilt: side * 0.16))
            p.append(Self.oval(side * 0.1, -0.79, 0.028, 0.14, .cheek, .head, tilt: side * 0.16))
        }
        p.append(Self.oval(0, -0.5, 0.205, 0.175, .fur, .head))
        p += Self.features(y: -0.52, gap: 0.09, size: 0.026, smile: false)
        p.append(Self.oval(0, -0.47, 0.022, 0.016, .ink, .head))
        p.append(Self.blob([(-0.028, -0.445), (0.028, -0.445), (0.024, -0.4), (-0.024, -0.4)], .white, .head))
        return p
    }

    private var bird: [DollPart] {
        var p = [Self.blob([(-0.2, -0.42), (-0.5, -0.5), (-0.52, -0.3), (-0.2, -0.22)], .furShade, .tail)]
        p += [Self.line([(-0.09, -0.12), (-0.09, -0.02), (-0.03, 0)], 0.028, .beak, .body),
              Self.line([(0.09, -0.12), (0.09, -0.02), (0.15, 0)], 0.028, .beak, .body)]
        for (x, y) in [(-0.05, -0.93), (0.03, -0.96)] { p.append(Self.oval(x, y, 0.035, 0.085, .furShade, .head, tilt: x * 4)) }
        p.append(Self.oval(0, -0.48, 0.33, 0.39, .fur))
        p.append(Self.oval(0.02, -0.33, 0.21, 0.22, .belly))
        p.append(Self.oval(-0.29, -0.4, 0.09, 0.2, .furShade, .armLeft, tilt: 0.25))
        p.append(Self.oval(0.29, -0.4, 0.09, 0.2, .furShade, .armRight, tilt: -0.25))
        p += Self.features(y: -0.62, gap: 0.125, size: 0.036, smile: false)
        p.append(Self.blob([(-0.08, -0.59), (0.08, -0.59), (0, -0.44)], .beak, .head))
        return p
    }

    /// Balık fanusuyla gelir: su kalır, balık içinde yüzer.
    private var fish: [DollPart] {
        var p = [Self.oval(0, -0.03, 0.27, 0.035, .outfitShade)]
        p.append(Self.oval(0, -0.44, 0.47, 0.42, .glass))
        p.append(Self.blob([(-0.52, -0.62), (0.52, -0.62), (0.44, -0.08), (0.14, 0), (-0.14, 0), (-0.44, -0.08)], .water))
        p += [Self.oval(-0.12, -0.09, 0.05, 0.03, .belly), Self.oval(0.03, -0.075, 0.07, 0.035, .furShade), Self.oval(0.16, -0.095, 0.045, 0.03, .belly)]
        p.append(Self.blob([(-0.14, -0.38), (-0.4, -0.56), (-0.33, -0.38), (-0.4, -0.2)], .furShade, .fish))
        p.append(Self.blob([(-0.1, -0.5), (0.02, -0.66), (0.12, -0.5)], .furShade, .fish))
        p.append(Self.oval(0.02, -0.38, 0.235, 0.165, .fur, .fish))
        p.append(Self.oval(0, -0.34, 0.075, 0.045, .furShade, .fish, tilt: 0.4))
        p += [Self.oval(0.13, -0.42, 0.036, 0.046, .ink, .fish), Self.oval(0.142, -0.44, 0.013, 0.016, .white, .fish)]
        p.append(Self.line([(0.17, -0.34), (0.2, -0.32), (0.23, -0.345)], 0.014, .ink, .fish))
        p.append(Self.oval(0, -0.83, 0.33, 0.045, .glass))
        p.append(Self.oval(-0.31, -0.56, 0.035, 0.11, .glass, tilt: 0.35))
        return p
    }

    private var turtle: [DollPart] {
        var p = [Self.oval(-0.55, -0.1, 0.09, 0.04, .skin, .tail, tilt: 0.3)]
        p += [Self.oval(-0.32, -0.08, 0.1, 0.09, .skin), Self.oval(0.2, -0.08, 0.1, 0.09, .skin)]
        p.append(Self.oval(0.42, -0.34, 0.1, 0.2, .skin, .head, tilt: 0.35))
        p.append(Self.oval(0.5, -0.56, 0.2, 0.185, .skin, .head))
        // Yüz kabuktan önce çizilir: başını çekince kabuğun ardında kalır.
        for x in [0.46, 0.6] {
            p.append(Self.oval(x, -0.6, 0.032, 0.042, .ink, .eye))
            p.append(Self.oval(x + 0.01, -0.62, 0.011, 0.013, .white, .eye))
        }
        p.append(Self.oval(0.43, -0.51, 0.038, 0.025, .cheek, .head))
        p.append(Self.line([(0.48, -0.49), (0.54, -0.455), (0.6, -0.49)], 0.015))
        p.append(Self.blob([(-0.56, -0.1), (-0.52, -0.66), (0.3, -0.76), (0.42, -0.1)], .shell))
        for (x, y, r) in [(-0.27, -0.33, 0.085), (-0.06, -0.42, 0.1), (0.15, -0.33, 0.08)] { p.append(Self.oval(x, y, r, r * 0.85, .shellShade)) }
        p.append(Self.oval(-0.06, -0.12, 0.44, 0.05, .belly))
        return p
    }

    /// Hayali arkadaş: buluttan bir gövde, başında bir yıldız ışığı.
    private var imaginary: [DollPart] {
        var p = [Self.line([(0, -0.74), (0.03, -0.84), (0.09, -0.9)], 0.024, .furShade, .head)]
        p += [Self.oval(0.11, -0.92, 0.075, 0.075, .glow, .head), Self.oval(0.11, -0.92, 0.035, 0.035, .white, .head)]
        for (x, y, r) in [(-0.27, -0.2, 0.15), (0.27, -0.2, 0.15), (-0.1, -0.15, 0.15), (0.11, -0.15, 0.15)] {
            p.append(Self.oval(x, y, r, r, .fur))
        }
        p.append(Self.oval(0, -0.46, 0.34, 0.31, .fur))
        p.append(Self.oval(-0.36, -0.4, 0.075, 0.1, .furShade, .armLeft, tilt: 0.7))
        p.append(Self.oval(0.36, -0.4, 0.075, 0.1, .furShade, .armRight, tilt: -0.7))
        p.append(Self.oval(-0.13, -0.64, 0.09, 0.045, .white, tilt: -0.5))
        p += Self.features(y: -0.48, gap: 0.12, size: 0.04)
        return p
    }
}

/// Kuklanın bir andaki duruşu: gövde `FriendPose`, artı kollar ve göz.
struct DollPose: Equatable {
    var body = FriendPose()
    var armLeft = 0.0
    var armRight = 0.0
    /// Hayali arkadaşın görünürlüğü.
    var alpha = 1.0
}

/// Kuklaların huyu: saf hesap, zamandan duruşa. `FriendMotion`'ın yanı başı.
enum DollMotion {
    static let length = 2.4

    static func rest(_ kind: FamilyDoll.Kind, t: Double) -> DollPose {
        var p = DollPose()
        p.body.stretch = 0.01 * sin(t * 2.3)
        p.body.head = 0.04 * sin(t * 1.5)
        switch kind {
        case .sibling: p.armLeft = 0.08 * sin(t * 2.2); p.armRight = -0.08 * sin(t * 2.2)
        case .friend: p.armLeft = 0.05 * sin(t * 1.8); p.body.lean = 0.02 * sin(t * 1.1)
        case .imaginary: p.body.lift = 0.05 + 0.03 * sin(t * 1.6); p.armLeft = 0.2 * sin(t * 2); p.armRight = -p.armLeft
        case .cat: p.body.tail = 0.16 * sin(t * 1.9)
        case .dog: p.body.tail = 0.3 * sin(t * 9)
        case .rabbit: p.body.head = 0.05 * sin(t * 2.8)
        case .hamster: p.body.stretch = 0.016 * sin(t * 5)
        case .bird: p.body.tail = 0.08 * sin(t * 3); p.armLeft = 0.04 * sin(t * 3); p.armRight = -p.armLeft
        // Balığın "başı" balığın kendisidir: suda salınır, fanus yerinde durur.
        case .fish: p.body.stretch = 0; p.body.head = 0.09 * sin(t * 1.7); p.body.tail = 0.05 * sin(t * 1.1)
        case .turtle: p.body.head = 0.07 * sin(t * 0.9)
        }
        return p
    }

    /// Öne gelince, dokununca ve seçilince bir kez oynadığı kendi hareketi.
    static func move(_ kind: FamilyDoll.Kind, z: Double) -> DollPose {
        guard z > 0, z < length else { return DollPose() }
        var p = DollPose()
        /// 0'dan 1'e çıkıp sona doğru iner: kol kalkar ve geri döner.
        let raise = min(1, z / 0.25) * min(1, max(0, (length - z) / 0.6))
        switch kind {
        case .sibling:
            // Kollar havada iki kez zıplar.
            p.body = FriendMotion.leap(z, height: 0.2, crouch: 0.12, air: 0.4)
                + FriendMotion.leap(z - 0.7, height: 0.14, crouch: 0.06, air: 0.34)
            p.armLeft = 2.1 * raise; p.armRight = -2.1 * raise
        case .friend:
            // El sallar.
            p.armRight = -(1.75 + 0.35 * sin(z * 13)) * raise
            p.body.lean = -0.06 * raise
            p.body.stretch = FriendMotion.squash(z, 0.08)
        case .imaginary:
            // Kaybolur, bir tur dönerek yeniden belirir.
            let u = min(1, z / 1.3)
            p.body.lift = 0.16 * FriendMotion.arc(u)
            p.body.spin = FriendMotion.ease(u) * 2 * .pi
            p.alpha = 1 - 0.5 * FriendMotion.arc(u)
            p.armLeft = 1.2 * raise; p.armRight = -1.2 * raise
        case .cat:
            p.body = FriendMotion.leap(z, height: 0.24, crouch: 0.26, air: 0.44)
            p.body.tail = FriendMotion.wobble(z - 0.2, 0.4, 12, 2.4)
        case .dog:
            // Kuyruğu gövdesini de sallar.
            p.body = FriendMotion.leap(z, height: 0.12, crouch: 0.08, air: 0.28)
                + FriendMotion.leap(z - 0.45, height: 0.12, crouch: 0.05, air: 0.28)
            p.body.tail = 0.5 * sin(z * 24) * raise
            p.body.lean = 0.05 * sin(z * 24) * raise
        case .rabbit:
            for i in 0..<3 {
                p.body = p.body + FriendMotion.leap(z - Double(i) * 0.5, height: 0.3 - 0.07 * Double(i), crouch: 0.08, air: 0.36)
            }
        case .hamster:
            // Yana yuvarlanıp kalkar.
            let u = min(1, z / 0.9)
            p.body.spin = FriendMotion.ease(u) * 2 * .pi
            p.body.lift = 0.14 * FriendMotion.arc(u)
            p.body.stretch = FriendMotion.squash(z - 0.9, 0.2)
        case .bird:
            let g = z < 1.4 ? FriendMotion.arc(z / 1.4) : 0
            p.body.lift = 0.3 * g
            p.armLeft = (1.1 + 0.7 * sin(z * 28)) * g; p.armRight = -p.armLeft
            p.body.stretch = FriendMotion.squash(z - 1.4, 0.14)
        case .fish:
            // Suyun içinde bir takla; fanus hafifçe sallanır.
            p.body.head = FriendMotion.ease(min(1, z / 1.1)) * 2 * .pi
            p.body.lean = FriendMotion.wobble(z, 0.06, 14, 2.2)
        case .turtle:
            // Başını kabuğuna çeker, bekler, uzatır.
            p.body.tail = z < 1.5 ? min(1, z / 0.25) * min(1, (1.5 - z) / 0.35) : 0
            p.body.stretch = FriendMotion.squash(z, 0.1)
        }
        return p
    }
}

extension DollPose {
    static func + (a: DollPose, b: DollPose) -> DollPose {
        DollPose(body: a.body + b.body, armLeft: a.armLeft + b.armLeft, armRight: a.armRight + b.armRight,
                 alpha: a.alpha * b.alpha)
    }
}
