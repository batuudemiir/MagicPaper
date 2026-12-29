import SwiftUI

/// "Masal ailem"in tepesi (karar: 26 Aralık 2026, Batuhan): çocuğun kişileri kendi
/// kuklalarıyla tepede bekler. Seçilen büyür ve kendi hareketini yapar; yeni eklenen sağdan
/// zıplayarak sıraya girer, ötekiler yer açar. Gece uyurlar. Aynı kişiler altta düğme
/// olarak durur; sahne VoiceOver'a gizlidir.
struct FamilyHillScene: View {
    let characters: [FamilyCharacter]
    let selectedID: UUID?
    /// Az önce eklenen kişi.
    let joinedID: UUID?
    let stage: RoomStage
    let isNight: Bool
    let onSelect: (UUID) -> Void

    @State private var joins = 0
    @State private var moves: [UUID: Int] = [:]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Adlar yan yana sığar; kalabalıkta yalnızca seçilenin adı yazar (hepsi altta).
    static let namesFit = 4

    /// `index`'in ortadan uzaklığı, birim.
    static func offset(_ index: Int, of count: Int) -> CGFloat {
        guard count > 0 else { return 0 }
        return (CGFloat(index) - CGFloat(count - 1) / 2) * min(78, 212 / CGFloat(count))
    }

    /// Kalabalıkta kuklalar biraz küçülür.
    static func crowding(_ count: Int) -> CGFloat { count > 6 ? 0.7 : count > 3 ? 0.92 : 1 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillScenery(stage: stage, isNight: isNight,
                        trees: [.init(x: 12, scale: 0.9), .init(x: 271, scale: 0.8, leaf: 1)])
            if characters.isEmpty {
                SignDrawing(isNight: isNight)
                    .frame(width: 124 * stage.unit, height: 104 * stage.unit)
                    .overlay(alignment: .top) {
                        SignQuestion().padding(.horizontal, MPSpacing.lg)
                            .frame(width: 112 * stage.unit, height: 41 * stage.unit)
                    }
                    .sceneArrival(0.15)
                    .standing(at: CGPoint(x: stage.middle, y: stage.crest + 6 * stage.unit))
            } else {
                MPClock(run: joins, seconds: MP.M.joinTotal, waits: joinedID != nil) { t in
                    ZStack(alignment: .topLeading) {
                        ForEach(Array(characters.enumerated()), id: \.element.id) { index, character in
                            person(character, index, t)
                        }
                    }
                    .frame(width: stage.width, height: stage.height, alignment: .topLeading)
                }
            }
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .accessibilityHidden(true)
        .onAppear { if joinedID != nil { joins += 1 } }
        .onChange(of: selectedID) { _, id in if let id { moves[id, default: 0] += 1 } }
    }

    private func person(_ character: FamilyCharacter, _ index: Int, _ t: Double) -> some View {
        let u = stage.unit, count = characters.count
        let joins = joinedID != nil && !reduceMotion
        let isNew = joins && character.id == joinedID
        let way = joins ? MPCurve.part(t, from: 0.15, to: 0.75) : 1
        let place = Self.offset(index, of: count)
        // Yeni gelen sona eklenir: ötekiler bir kişilik sıradan yeni yerlerine kayar.
        let before = isNew ? 180 : Self.offset(index, of: max(count - 1, 1))
        let spot = joins ? before + (place - before) * CGFloat(isNew ? way : MPCurve.easeOut(way)) : place
        let lift = isNew ? CGFloat(sin(.pi * way)) * 92 * u : 0
        let isOn = character.id == selectedID
        let doll = FamilyDoll(character)
        let height = (doll.kind == .sibling || doll.kind == .friend ? 92 : 78) * Self.crowding(count) * u
        let foot = stage.spot(spot)
        return ZStack(alignment: .topLeading) {
            GroundShadow(width: height * 0.6 * (1 - lift / (300 * u))).position(x: foot.x, y: foot.y + 4 * u)
            Button {
                MPHaptics.tap()
                if !isNight { MPSound.play(.twinkle) }
                if isOn { moves[character.id, default: 0] += 1 } else { onSelect(character.id) }
            } label: {
                FamilyDollFigure(doll: doll, height: height, move: isNight ? 0 : moves[character.id, default: 0],
                                 sleepy: isNight ? 1 : 0, lively: !stage.isAway)
                    .scaleEffect(isOn ? 1.12 : 1, anchor: .bottom)
                    .animation(MP.M.gated(MP.M.Hill.jelly), value: isOn)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .sceneArrival(isNew ? 0 : 0.2 + Double(index) * 0.08)
            .standing(at: CGPoint(x: foot.x, y: foot.y + 5 * u - lift))
            .opacity(isNew && t <= 0.15 ? 0 : 1)
            if count <= Self.namesFit || isOn {
                SceneLabel(text: character.name, isOn: isOn).position(x: foot.x, y: foot.y + 19 * u)
            }
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .zIndex(isOn ? 1 : 0)
    }
}

private struct SignQuestion: View {
    var body: some View {
        Text("Kim gelsin?").mpText(.cardTitle).foregroundStyle(MP.C.Meadow.ink)
            .lineLimit(1).minimumScaleFactor(0.6)
            .dynamicTypeSize(...DynamicTypeSize.large)
            .accessibilityIdentifier("roomScene.label")
    }
}

/// Boş tepedeki tahta tabela; dibi tuvalin 6 birim üstünde.
private struct SignDrawing: View {
    let isNight: Bool

    var body: some View {
        Canvas { context, size in
            let c = context.placed(size.width / 2, size.height * 98 / 104, scaleX: size.width / 124)
            let wood = isNight ? MP.C.Pages.woodNight : MP.C.Pages.wood
            c.oval(0, 0, 34, 5, MP.C.World.ground)
            c.box(-3.5, -64, 7, 66, 3, wood)
            c.box(-56, -95, 112, 42, 10, wood)
            c.box(-56, -98, 112, 41, 10, MP.C.Pages.board)
        }
    }
}
