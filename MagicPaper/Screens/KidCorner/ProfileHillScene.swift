import SwiftUI

/// Profil'in tepesi (karar: 26 Aralık 2026, Batuhan): çocuğun resmi şövalede, yanında
/// "Büyükler için" kapısı. Resim "Profilini düzenle"yi açar; çocuk değişince tuval döner.
/// Kapı ebeveyn odasının çocuk alanındaki tek girişi: dokununca kilidi sallanır, sahne
/// kapıdan büyür (`ParentDoorShrink`).
struct ProfileHillScene: View {
    let name: String
    let level: String
    let avatar: ProfileAvatar
    let stage: RoomStage
    let isNight: Bool
    let onPicture: () -> Void
    let onDoor: () -> Void

    @EnvironmentObject private var app: MPAppState
    @State private var previous: ProfileAvatar?
    @State private var flips = 0
    @State private var hops = 0
    @State private var rattles = 0

    private static let easelX: CGFloat = 88
    private static let doorX: CGFloat = 216
    /// Kapının tepedeki boyu, `RoomArt.door`'a oranla.
    static let doorScale: CGFloat = 0.47
    /// Tuvalin altının tepeden yüksekliği ve tuvalin boyu.
    private static let ledge: CGFloat = 25
    private static let canvas: CGFloat = 98

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillScenery(stage: stage, isNight: isNight,
                        trees: [.init(x: 8, scale: 0.85), .init(x: 150, scale: 0.72, leaf: 1)])
            easel
            door
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .onChange(of: avatar) { old, _ in
            previous = old
            flips += 1
        }
    }

    // MARK: - Şövale

    private var easel: some View {
        let u = stage.unit
        let foot = stage.at(Self.easelX)
        return Button {
            hops += 1
            onPicture()
        } label: {
            ZStack(alignment: .bottom) {
                EaselDrawing(isNight: isNight)
                portrait
                    .frame(width: Self.canvas * u, height: Self.canvas * u)
                    .mpGlobalFrame { ProfileFlight.shared.card = $0 }
                    // Yeni resim uçarak gelirken yeri boş durur.
                    .opacity(app.avatarInFlight ? 0 : 1)
                    .offset(y: -(Self.ledge + 5) * u)
            }
            .frame(width: 118 * u, height: 132 * u)
            .overlay(alignment: .bottomTrailing) {
                MPIcon("pencil", size: MP.G.sm, weight: .bold)
                    .foregroundStyle(MPColor.actionPrimary)
                    .frame(width: 26 * u, height: 26 * u)
                    .background(MP.C.Pages.white, in: Circle())
                    .background { Circle().fill(MP.C.World.ground).offset(y: MP.E.width) }
                    .offset(x: -2 * u, y: -(Self.ledge - 2) * u)
            }
            .sceneHop(hops)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(name), \(level)")
        .accessibilityHint("Profil resmini seçmeyi açar")
        .sceneArrival(0.12)
        .standing(at: CGPoint(x: foot.x, y: foot.y + 5 * u))
    }

    private var portrait: some View {
        MPClock(run: flips, seconds: MP.M.ProfileBeat.flipTotal) { t in
            let flip = ProfileEditMotion.flip(at: t)
            PortraitCanvas(avatar: flip.showsNew ? avatar : previous ?? avatar, radius: 20 * stage.unit)
                .overlay {
                    if isNight {
                        MP.C.Pages.veil.opacity(0.6)
                            .clipShape(RoundedRectangle(cornerRadius: 20 * stage.unit, style: .continuous))
                    }
                }
                .scaleEffect(x: flip.width, y: 1)
                .rotationEffect(.radians(flip.turn), anchor: .bottom)
        }
    }

    // MARK: - Kapı

    private var door: some View {
        let u = stage.unit
        let foot = stage.at(Self.doorX)
        let side = 2 * (RoomArt.doorRadius + 14) * Self.doorScale * u
        return ZStack(alignment: .topLeading) {
            Button {
                rattles += 1
                onDoor()
            } label: {
                Canvas { context, size in
                    RoomArt.door(context.placed(size.width / 2, size.height / 2, scaleX: Self.doorScale * u),
                                 frame: DoorFrame())
                }
                .frame(width: side, height: side)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { app.router.doorCardFrame = $0 }
                .mpPose(on: rattles, seconds: MP.M.doorRattle, anchor: .bottom) { t in
                    guard t > 0, t < MP.M.doorRattle else { return .rest }
                    return MPPose(angle: 0.07 * exp(-5 * t) * sin(30 * t))
                }
                // Ad da kapının dokunma alanında.
                .frame(height: side + 26 * u, alignment: .top)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Büyükler için")
            .accessibilityHint("Face ID ya da büyük şifresiyle açılır")
            .sceneArrival(0.26)
            .standing(at: CGPoint(x: foot.x, y: foot.y + 28 * u))
            SceneLabel(text: "Büyükler için", isOn: true)
                .position(x: foot.x, y: foot.y + 17 * u)
                .allowsHitTesting(false)
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
    }
}

/// Şövale; ayakları tuvalin 3 birim üstünde. Tuval rafa oturur.
private struct EaselDrawing: View {
    let isNight: Bool

    var body: some View {
        Canvas { context, size in
            let c = context.placed(size.width / 2, size.height * 129 / 132, scaleX: size.width / 118)
            let wood = isNight ? MP.C.World.trunkNight : MP.C.World.trunk
            c.oval(0, 0, 36, 4, MP.C.World.ground)
            c.line([(-9, -60), (-30, 1)], wood, 5.5)
            c.line([(9, -60), (30, 1)], wood, 5.5)
            c.box(-56, -27, 112, 6, 3, isNight ? MP.C.Pages.woodNight : MP.C.Pages.wood)
        }
    }
}
