import SwiftUI

// Okuma sayfasının altındaki tepe (karar: 25 Aralık 2026, Batuhan). Sayfa başına bir
// taş; masalın arkadaşı bulunduğu taşta durur. Sayfanın içinde değil kontrol
// katmanındadır: sayfa kıvrılırken tepe yerinde kalır. Kendi kendine kıpırdamaz.

/// Arkadaş parmağın altında.
struct ReaderDrag: Equatable {
    var x: CGFloat
    var page: Int
    /// Bırakıldı; sayfa gelene kadar arkadaş bırakıldığı yerde bekler.
    var released = false
}

struct ReaderHill: View {
    let theme: MP.ReadTheme
    let path: ReaderPath
    let safeArea: EdgeInsets
    let page: Int
    let night: Bool
    let companionID: String?
    /// Resminde masalın arkadaşı olan sayfalar.
    let friendPages: Set<Int>
    let flagPage: Int?
    let pageLabel: String
    @ObservedObject var room: ReaderPageRoom
    @Binding var drag: ReaderDrag?
    let onSeek: (Int) -> Void
    /// Arkadaşa dokunuldu: kontroller geri gelir.
    let onTouch: () -> Void
    let onDragging: (Bool) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var progress: Double { ReaderPath.progress(page: page, count: path.count) }
    private var friend: WorldFriend? { WorldFriend(companionID: companionID) }
    private var inArt: Set<Int> { friend == nil ? [] : friendPages.subtracting(room.lostArt) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            ReaderGround(path: path, safeArea: safeArea, colors: .of(theme), page: page, night: night,
                         trees: ReaderPath.treeScale(open: room.text[page]?.open ?? 0, compact: path.compact),
                         moon: progress)
                .animation(MP.M.gated(night ? MP.M.slow : MP.M.pop), value: page)
                .animation(MP.M.gated(MP.M.base), value: theme)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            if inArt.contains(page), drag == nil {
                ReaderStoneLeaf()
                    .position(x: path.stone(page).x, y: path.stone(page).y - 5)
                    .transition(.opacity)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            touchStrip

            if let flagPage {
                flag(flagPage)
            }

            ReaderWalker(friend: friend, path: path, page: page, night: night, inArt: inArt,
                         sleepy: night ? 0.55 * progress : 0, room: room, safeArea: safeArea, drag: $drag)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .frame(width: path.size.width, height: path.size.height, alignment: .topLeading)
        .coordinateSpace(.named(Self.space))
        .animation(MP.M.gated(MP.M.spring), value: flagPage)
        // Kapsayıcı tek öğeye çökerse patikanın çerçevesi ağaçları da sarar ve
        // VoiceOver dokunuşu tepenin üstüne, sayfaya düşer.
        .accessibilityElement(children: .contain)
        .accessibilitySortPriority(-1)
    }

    // MARK: - Dokunma

    /// Tepenin üstü: arkadaşı ya da patikayı sürüklemek gezdirir, taşa dokunmak
    /// götürür. VoiceOver'da yukarı/aşağı kaydırma bir sayfa ileri/geri gider.
    private var touchStrip: some View {
        let top = path.crest - 12, left = path.x(0) - 24
        let width = path.x(path.count - 1) - path.x(0) + 48
        return ZStack(alignment: .topLeading) {
            strip.frame(width: width, height: path.size.height - top + safeArea.bottom)
                .offset(x: left, y: top)
            // Duran arkadaşın kendisi de tutulur.
            strip.frame(width: 56, height: path.friendHeight)
                .offset(x: path.x(page) - 28, y: path.stone(page).y - path.friendHeight)
                .accessibilityHidden(true)
        }
        .frame(width: path.size.width, height: path.size.height, alignment: .topLeading)
    }

    private var strip: some View {
        Color.clear
            .contentShape(Rectangle())
            .onTapGesture(coordinateSpace: .named(Self.space)) { point in
                let target = path.page(at: point.x)
                guard target != page, abs(point.x - path.x(page)) > 22 else { return onTouch() }
                MPHaptics.selection()
                onSeek(target)
            }
            .mpGesture(dragGesture) {
                // Yarıda kesildi: sayfa değişmez, arkadaş taşına döner.
                guard let drag, !drag.released else { return }
                self.drag = nil
                onDragging(false)
            }
            .accessibilityElement()
            .accessibilityIdentifier("reader.path")
            .accessibilityLabel("Sayfa")
            .accessibilityValue(pageLabel)
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: if page + 1 < path.count { onSeek(page + 1) }
                case .decrement: if page > 0 { onSeek(page - 1) }
                @unknown default: break
                }
            }
    }

    static let space = "reader.hill"

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 6, coordinateSpace: .named(Self.space))
            .onChanged { value in
                let start = drag?.released == true ? nil : drag
                if start == nil { onDragging(true) }
                let x = path.onPath(path.x(page) + value.translation.width)
                let over = path.page(at: x)
                if let start, start.page != over { MPHaptics.selection() }
                drag = ReaderDrag(x: x, page: over)
            }
            .onEnded { _ in
                guard let last = drag else { return }
                if last.page == page {
                    drag = nil
                } else {
                    drag?.released = true
                    onSeek(last.page)
                }
                onDragging(false)
            }
    }

    // MARK: - Bayrak

    private func flag(_ planted: Int) -> some View {
        let foot = path.stone(planted)
        return Button { onSeek(planted) } label: {
            Canvas { context, size in
                let c = context.placed(size.width / 2 - 5, size.height)
                c.line([(0, 0), (0, -34)], MP.C.Trail.pole, 3)
                c.shape([(1, -34), (20, -27), (1, -19)], MP.C.Trail.flag)
            }
            .frame(width: MP.S.tapMin, height: MP.S.tapMin)
            .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .accessibilityLabel("Kaldığın yere dön")
        .position(x: foot.x + 5, y: foot.y - MP.S.tapMin / 2)
        .transition(reduceMotion ? .opacity : .scale(scale: 0.1, anchor: .bottom).combined(with: .opacity))
    }
}

// MARK: - Zemin

/// Uzak ağaçlar, ay, tepe, iz ve taşlar.
private struct ReaderGround: View, Animatable {
    let path: ReaderPath
    /// Tepe güvenli alanın dışına, ekranın dibine ve yanlarına kadar iner.
    let safeArea: EdgeInsets
    let colors: MP.C.Trail
    let page: Int
    let night: Bool
    var trees: CGFloat
    var moon: Double

    var animatableData: AnimatablePair<CGFloat, Double> {
        get { AnimatablePair(trees, moon) }
        set { trees = newValue.first; moon = newValue.second }
    }

    /// Ağaçların yeri (genişliğe oran), boyu ve türü.
    private static let row: [(x: CGFloat, scale: CGFloat, pine: Bool)] = [
        (0.05, 1.05, false), (0.163, 0.7, true), (0.326, 0.55, false),
        (0.589, 0.62, true), (0.759, 0.72, false), (0.95, 1.1, true)
    ]

    var body: some View {
        let top = path.crest - 150
        let height = path.size.height - top + safeArea.bottom
        Canvas { context, size in
            let c = context.placed(safeArea.leading, -top)
            if night {
                let at = path.moon(moon)
                RoomArt.moon(c.placed(at.x, at.y, scaleX: path.compact ? 0.42 : 0.8, alpha: 0.9), color: MP.C.Trail.star)
            }
            for tree in Self.row where !(night && tree.x > 0.1 && tree.x < 0.38) {
                let x = tree.x * path.size.width
                let t = c.placed(x, path.rimY(x) + 5, scaleX: tree.scale * trees * 1.32)
                if tree.pine {
                    t.shape([(0, -62), (17, 0), (-17, 0)], colors.far)
                } else {
                    t.box(-2.5, -20, 5, 24, 2, colors.far)
                    t.oval(0, -38, 17, 22, colors.far)
                }
            }
            for (x, radius) in [(CGFloat(0.21), CGFloat(1.06)), (0.84, 0.92)] {
                let r = radius * max(path.size.width, 1)
                c.dot(x * path.size.width, path.crest + 11 + r, r, colors.far)
            }
            c.dot(path.size.width / 2, path.crest + path.radius, path.radius, colors.hill)
            trail(c)
        }
        .frame(width: path.size.width + safeArea.leading + safeArea.trailing, height: max(0, height))
        .offset(x: -safeArea.leading, y: top)
    }

    private func trail(_ c: GraphicsContext) {
        let from = path.x(0) - 8, to = path.x(path.count - 1) + 8
        let points = (0...24).map { step -> (CGFloat, CGFloat) in
            let p = path.ground(from + (to - from) * CGFloat(step) / 24)
            return (p.x, p.y)
        }
        c.line(points, colors.trail.opacity(0.55), 12)
        for stone in 0..<path.count {
            let at = path.stone(stone), r = path.stoneRadius, passed = stone <= page
            if night {
                c.star(at.x, at.y, r * (passed ? 1.05 : 0.8), passed ? MP.C.Trail.star : colors.stone.opacity(0.7))
            } else {
                let oval = Path(ellipseIn: CGRect(x: at.x - r, y: at.y - r * 0.72, width: 2 * r, height: 1.44 * r))
                if passed {
                    c.fill(oval, with: .color(colors.stone))
                } else {
                    c.fill(oval, with: .color(colors.hill))
                    c.stroke(oval, with: .color(colors.stone.opacity(0.7)), lineWidth: 2)
                }
            }
        }
    }
}

/// Arkadaş resmin içindeyken taşında kalan yaprak.
private struct ReaderStoneLeaf: View {
    var body: some View {
        Canvas { context, size in
            let c = context.placed(size.width / 2, size.height / 2, turn: 0.5)
            var leaf = Path()
            leaf.move(to: CGPoint(x: -10, y: 0))
            leaf.addQuadCurve(to: CGPoint(x: 10, y: 0), control: CGPoint(x: 0, y: -12))
            leaf.addQuadCurve(to: CGPoint(x: -10, y: 0), control: CGPoint(x: 0, y: 12))
            c.fill(leaf, with: .color(MP.C.Trail.leaf))
            c.line([(-13, 0), (6, 0)], MP.C.Trail.pole.opacity(0.6), 1.4)
        }
        .frame(width: 30, height: 24)
    }
}

// MARK: - Arkadaş

/// Taşta duran, sayfa değişince bir kez yola çıkan arkadaş; beş arkadaştan biri
/// değilse fener. Yol bitince kare çizimi durur.
private struct ReaderWalker: View {
    let friend: WorldFriend?
    let path: ReaderPath
    let page: Int
    let night: Bool
    let inArt: Set<Int>
    let sleepy: Double
    @ObservedObject var room: ReaderPageRoom
    let safeArea: EdgeInsets
    @Binding var drag: ReaderDrag?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var walk: ReaderWalk?
    @State private var start: Date?

    var body: some View {
        TimelineView(.animation(paused: start == nil)) { timeline in
            if let drag {
                figure(ReaderFriendPose(foot: CGPoint(x: drag.x, y: path.ground(drag.x).y - (drag.released ? 0 : 9)),
                                        height: path.friendHeight * (drag.released ? 1 : 1.12)))
            } else {
                let moving = start == nil ? nil : walk
                let act = moving ?? .rest(page: page, inArt: inArt.contains(page))
                let t = start.map { max(0, timeline.date.timeIntervalSince($0)) } ?? 0
                if let pose = act.pose(t, path: path, art: art(of: act), night: night) {
                    figure(pose)
                }
            }
        }
        .onChange(of: page) { old, new in
            let from = drag?.x
            drag = nil
            guard !reduceMotion else { return }
            walk = .between(old, new, path: path, inArt: inArt, fromX: from)
            start = Date()
        }
        .task(id: start) {
            guard start != nil, let walk else { return }
            try? await Task.sleep(for: .seconds(walk.duration(night: night)))
            guard !Task.isCancelled else { return }
            start = nil
        }
    }

    /// Sayfa tam ekran, tepe güvenli alanda çizilir.
    private func art(of walk: ReaderWalk) -> ReaderArtSpot? {
        guard let page = walk.artPage, var spot = room.art[page] else { return nil }
        spot.base.x -= safeArea.leading
        spot.base.y -= safeArea.top
        return spot
    }

    private func figure(_ pose: ReaderFriendPose) -> some View {
        Color.clear
            .frame(width: 0, height: 0)
            .overlay(alignment: .bottom) {
                Group {
                    if let friend {
                        FriendFigure(friend: friend, height: pose.height, sleepy: CGFloat(sleepy), lively: false)
                    } else {
                        ReaderLantern(height: pose.height, night: night)
                    }
                }
                .fixedSize()
                .scaleEffect(x: 1 - pose.stretch * 0.7, y: 1 + pose.stretch, anchor: .bottom)
                .rotationEffect(.radians(pose.lean), anchor: .bottom)
                .opacity(pose.opacity)
            }
            .offset(x: pose.foot.x, y: pose.foot.y)
    }
}

/// Beş arkadaştan biri olmayan masalın yolcusu.
private struct ReaderLantern: View {
    let height: CGFloat
    let night: Bool

    var body: some View {
        Canvas { context, size in
            // `RoomArt.lantern` -22 ile 11 arasında çizer.
            let s = size.height / 36
            RoomArt.lantern(context.placed(size.width / 2, size.height - 11 * s, scaleX: s), glow: night ? 1 : 0.75)
        }
        .frame(width: height * 1.15, height: height)
    }
}
