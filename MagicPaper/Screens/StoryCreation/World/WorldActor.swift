import SwiftUI
import StoryEngine

// Masal oluşturma dünyasının oyuncuları (karar: 23 Aralık 2026, Batuhan).

/// Tepede duran: beşliden biri, Masal ailem'den biri ya da Sürpriz paketi.
enum WorldActor: Hashable {
    case friend(WorldFriend)
    /// Masal ailem'den biri: kendi kuklasıyla.
    case family(FamilyDoll)
    /// Çizimi olmayan arkadaş: simgeli yuvarlak.
    case medal(symbol: String)
    case surprise

    var color: Color {
        switch self {
        case .friend(let friend): friend.color
        case .family(let doll):
            switch doll.kind {
            case .sibling: MP.C.World.hedgehogSky
            case .friend: MP.C.World.catSky
            // Kuklanın dört renginden hiçbiri göğünde kaybolmasın: pembe hayali
            // arkadaş pembe gökte, sarı kuş sarı gökte görünmüyordu.
            case .imaginary, .turtle: MP.C.World.owlSky
            case .bird, .fish: MP.C.World.hedgehogSky
            case .cat, .dog, .rabbit, .hamster: MP.C.World.foxSky
            }
        case .medal, .surprise: MP.C.World.lilac
        }
    }

    /// Tepedeki boyu, ekran yüksekliğine oran.
    var stature: CGFloat {
        switch self {
        case .friend(let friend): friend.stature
        case .family(let doll):
            switch doll.kind {
            case .friend: 0.25
            case .sibling, .imaginary, .rabbit: 0.22
            case .cat, .dog: 0.19
            case .bird, .fish, .hamster: 0.16
            case .turtle: 0.13
            }
        case .medal: 0.2
        case .surprise: 0.25
        }
    }
}

/// "Kim gelsin?"te bir koltuk. Sıra hiç değişmez: çocuk arkadaşını yerinden bulur.
enum CreationSeat: Identifiable, Equatable {
    case friend(CompanionChoice)
    case family(FamilyCharacter)
    case surprise

    static func == (a: CreationSeat, b: CreationSeat) -> Bool { a.id == b.id }

    /// Beşli sabit sırasıyla, sonra Masal ailem, en sonda Sürpriz.
    static func seats(friends: [CompanionChoice], family: [FamilyCharacter]) -> [CreationSeat] {
        StoryCreationSteps.orderedLittleFriends(friends).map(CreationSeat.friend)
            + family.map(CreationSeat.family) + [.surprise]
    }

    var id: String {
        switch self {
        case .friend(let friend): friend.id
        case .family(let character): character.id.uuidString
        case .surprise: "surprise"
        }
    }

    var name: String {
        switch self {
        case .friend(let friend): friend.name
        case .family(let character): character.name
        case .surprise: "Sürpriz"
        }
    }

    var actor: WorldActor {
        switch self {
        case .friend(let friend): WorldFriend(companionID: friend.id).map(WorldActor.friend) ?? .medal(symbol: "pawprint.fill")
        case .family(let character): .family(FamilyDoll(character))
        case .surprise: .surprise
        }
    }

    /// Büyük düğmenin sözü.
    var invitation: String {
        if case .surprise = self { return "Sürpriz olsun" }
        return "\(name) gelsin"
    }

    /// Öne gelince söylenen cümle.
    var intro: MPVoiceLine? {
        switch self {
        case .friend(let friend): LittleCreationCopy.intro(for: friend.id, name: friend.name)
        case .family(let character): LittleCreationCopy.familyIntro(name: character.name, relation: character.relation.kind)
        case .surprise: LittleCreationCopy.surpriseIntro
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .friend: name
        case .family(let character): "\(name), \(FamilyCharacterCopy.relation(character.relation.kind))"
        case .surprise: "Sürpriz, arkadaşı biz seçelim"
        }
    }
}

/// Oyuncunun tam boy hâli. Alt kenarı ayağıdır.
struct WorldActorFigure: View {
    let actor: WorldActor
    let height: CGFloat
    /// Artınca kendi hareketini bir kez oynar.
    var move = 0
    var sleepy: CGFloat = 0
    var lively = true

    @State private var hop = Hop()

    var body: some View {
        Group {
            switch actor {
            case .friend(let friend):
                FriendFigure(friend: friend, height: height, move: move, sleepy: sleepy, lively: lively)
            case .family(let doll):
                FamilyDollFigure(doll: doll, height: height, move: move, sleepy: sleepy, lively: lively)
            case .medal(let symbol):
                WorldMedal(symbol: symbol, size: height).hops(hop)
            case .surprise:
                SurpriseBox(height: height, lively: lively).hops(hop)
            }
        }
        .onChange(of: move) { _, _ in hop.jump(height * 0.18) }
        .accessibilityHidden(true)
    }
}

extension FamilyDoll {
    init(_ character: FamilyCharacter) {
        let kind: Kind = switch character.relation.kind {
        case .sibling: .sibling
        case .friend: .friend
        case .imaginary: .imaginary
        case .animal: Self.animal(kindID: character.relation.animalKindID)
        }
        self.init(kind: kind, look: Self.look(of: character.id))
    }
}

/// Çizimi olmayan arkadaşın yuvarlağı: tepede bir düğme gibi durur.
private struct WorldMedal: View {
    let symbol: String
    let size: CGFloat

    var body: some View {
        MPIcon(symbol, size: size * 0.46, weight: .semibold)
            .foregroundStyle(MP.C.introPurple)
            .frame(width: size, height: size)
            .background(MP.C.introPaper, in: Circle())
            .background {
                Circle().fill(MP.C.World.edgeLilac).offset(y: MP.E.widthLG)
            }
    }
}

/// Sürpriz paketi: arada bir kapağı aralanır, içinden iki göz bakar.
struct SurpriseBox: View {
    let height: CGFloat
    var lively = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill

    private var moves: Bool { lively && !reduceMotion && !holdsStill }

    var body: some View {
        TimelineView(.animation(minimumInterval: MP.M.RagiBeat.frame, paused: !moves)) { timeline in
            let t = moves ? timeline.date.timeIntervalSinceReferenceDate : 0
            Canvas { context, size in
                Self.draw(in: &context, size: size, t: t, still: !moves)
            }
        }
        .frame(width: height * 1.1, height: height)
        .accessibilityHidden(true)
    }

    private static func draw(in context: inout GraphicsContext, size: CGSize, t: Double, still: Bool) {
        typealias C = MP.C.Creation
        let unit = size.height
        let w = unit * 0.92, h = unit * 0.62
        // Kapak yavaşça aralanır, arada bir de kutu titrer.
        let gap = still ? 0 : max(0, sin(t * 1.9) - 0.55) * 1.5
        let beat = t.truncatingRemainder(dividingBy: 2.6)
        let shiver = still || beat > 0.5 ? 0 : 0.05 * sin(beat * 38) * (1 - beat / 0.5)
        let rise = CGFloat(gap) * unit * 0.088

        var box = context
        box.translateBy(x: size.width / 2, y: size.height)
        box.rotate(by: .radians(shiver))
        func fill(_ rect: CGRect, _ radius: CGFloat, _ color: Color, in c: GraphicsContext) {
            c.fill(Path(roundedRect: rect, cornerRadius: radius, style: .continuous), with: .color(color))
        }
        let lid = -h - rise
        fill(CGRect(x: -w * 0.435, y: lid - 1, width: w * 0.87, height: h * 0.5), unit * 0.06, C.boxInside, in: box)
        if gap > 0.12 {
            let look = CGFloat(sin(t * 1.8)) * unit * 0.012
            for side in [-1.0, 1.0] {
                let x = CGFloat(side) * w * 0.13, y = -h - rise * 0.25
                let white = unit * 0.05, pupil = unit * 0.028
                box.fill(Path(ellipseIn: CGRect(x: x - white, y: y - white, width: white * 2, height: white * 2)),
                         with: .color(MP.C.introPaper))
                box.fill(Path(ellipseIn: CGRect(x: x + look - pupil, y: y - pupil, width: pupil * 2, height: pupil * 2)),
                         with: .color(MP.C.introInk))
            }
        }
        fill(CGRect(x: -w * 0.44, y: -h, width: w * 0.88, height: h), unit * 0.08, C.box, in: box)
        box.fill(Path(CGRect(x: -w * 0.44, y: -h, width: w * 0.88, height: h * 0.13)), with: .color(MP.C.World.ground))
        box.fill(Path(CGRect(x: -w * 0.08, y: -h, width: w * 0.16, height: h)), with: .color(C.boxRibbon))

        var top = box
        top.translateBy(x: -w * 0.48, y: lid)
        top.rotate(by: .radians(-0.12 * gap))
        fill(CGRect(x: 0, y: -h * 0.2, width: w * 0.96, height: h * 0.27), unit * 0.05, C.boxLid, in: top)
        top.fill(Path(CGRect(x: w * 0.4, y: -h * 0.2, width: w * 0.16, height: h * 0.27)), with: .color(C.boxRibbon))
        for side in [-1.0, 1.0] {
            var loop = top
            loop.translateBy(x: w * 0.48 + CGFloat(side) * unit * 0.11, y: -h * 0.2 - unit * 0.055)
            loop.rotate(by: .radians(side * -0.45))
            loop.fill(Path(ellipseIn: CGRect(x: -unit * 0.12, y: -unit * 0.065, width: unit * 0.24, height: unit * 0.13)),
                      with: .color(C.boxRibbon))
            loop.fill(Path(ellipseIn: CGRect(x: -unit * 0.055, y: -unit * 0.026, width: unit * 0.11, height: unit * 0.052)),
                      with: .color(C.boxBow))
        }
        let knot = unit * 0.045
        top.fill(Path(ellipseIn: CGRect(x: w * 0.48 - knot, y: -h * 0.22 - knot, width: knot * 2, height: knot * 2)),
                 with: .color(C.boxRibbon))
    }
}

/// Oyuncunun yuvarlak yüzü: yüz sırasında ve kitabın kapağında.
struct WorldActorFace: View {
    let actor: WorldActor
    let size: CGFloat

    var body: some View {
        Circle()
            .fill(actor.color)
            .overlay {
                switch actor {
                case .friend(let friend):
                    Image(decorative: "profile_character_\(friend.rawValue)").resizable().scaledToFit()
                case .family(let doll):
                    FamilyDollFace(doll: doll, size: size)
                case .medal(let symbol):
                    MPIcon(symbol, size: size * 0.5, weight: .semibold).foregroundStyle(MP.C.introPurple)
                case .surprise:
                    SurpriseBox(height: size * 0.66, lively: false)
                }
            }
            .clipShape(Circle())
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
