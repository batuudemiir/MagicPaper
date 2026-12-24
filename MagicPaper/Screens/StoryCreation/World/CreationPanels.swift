import SwiftUI
import StoryEngine

// Tepenin üstündeki üç panel: yüzler, türler, konular. Yalnızca çizer ve
// dokunuşu haber verir; sırayı `CreationWorldView` oynatır.

/// Panelin kabı: içerik sığmazsa kayar, sığarsa kaymaz.
private struct PanelScroll<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView(showsIndicators: false) {
            content().frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        // Normal yazıda karoların yaylanması kenarda kesilmesin.
        .scrollClipDisabled(!typeSize.isAccessibilitySize)
    }
}

/// Karolar panel öne gelince sırayla kabarır.
private struct PanelPop: ViewModifier {
    let shown: Bool
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(shown || reduceMotion ? 1 : 0.6)
            .opacity(shown ? 1 : 0)
            .animation(reduceMotion ? MP.M.base : MP.M.pop.delay(shown ? 0.3 + Double(index) * 0.06 : 0), value: shown)
    }
}

/// Dokunulan kart: basılır, rengi mora döner; ötekiler geri çekilir.
private struct ChosenCard: ViewModifier {
    let isChosen: Bool
    let recedes: Bool
    @State private var hop = Hop()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .hops(hop)
            .scaleEffect(recedes && !reduceMotion ? 0.95 : 1)
            .opacity(recedes ? 0.45 : 1)
            .animation(MP.M.gated(MP.M.base), value: recedes)
            .onChange(of: isChosen) { _, chosen in if chosen { hop.jump(MP.S.x1) } }
    }
}

// MARK: - 1 · Kim gelsin?

struct CreationFriendPanel: View {
    let seats: [CreationSeat]
    let current: Int
    let newFriendIDs: Set<String>
    let hop: Hop
    let onFace: (Int) -> Void
    let onChoose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var seat: CreationSeat { seats[min(current, seats.count - 1)] }
    private var faceSize: CGFloat { seats.count == 7 ? MP.S.x7 + MP.S.x1 : MP.S.x8 }

    var body: some View {
        VStack(spacing: MP.S.x3) {
            PanelScroll {
                VStack(spacing: MP.S.x3) {
                    VStack(spacing: 0) {
                        WorldTitle(text: seat.name, style: .cover)
                        // Boş cümle de satırını tutar: düğme yerinden oynamaz.
                        Text(LocalizedStringKey(seat.intro?.text ?? " "))
                            .mpText(.body)
                            .foregroundStyle(MPColor.textSecondary)
                            .multilineTextAlignment(.center)
                            // En az iki satır; büyük yazıda cümle kesilmez, panel kayar.
                            .lineLimit(2...)
                            .fixedSize(horizontal: false, vertical: true)
                            .id(seat.id)
                            .transition(.opacity)
                    }
                    .animation(MP.M.gated(MP.M.base), value: seat.id)
                    faces
                }
            }
            MPButton(title: seat.invitation, size: .hero, fullWidth: true, chunky: true, action: onChoose)
                .padding(.bottom, MP.S.x2)
        }
    }

    private var faces: some View {
        VStack(spacing: MP.S.x3) {
            ForEach(StoryCreationSteps.faceRows(count: seats.count), id: \.lowerBound) { row in
                HStack(spacing: 0) { faceRow(row) }
            }
        }
    }

    private func faceRow(_ row: Range<Int>) -> some View {
        ForEach(row, id: \.self) { i in
            let seat = seats[i]
            let on = i == current
            Button { onFace(i) } label: {
                WorldActorFace(actor: seat.actor, size: faceSize)
                    .padding(MP.E.width)
                    .background(on ? MP.C.introPurple : MP.C.introPaper, in: Circle())
                    .background { Circle().fill(MP.C.World.ground).offset(y: MP.E.width) }
                    .overlay(alignment: .topTrailing) {
                        if newFriendIDs.contains(seat.id) { newBadge }
                    }
                    .scaleEffect(on && !reduceMotion ? 1.16 : 1)
                    .hops(on ? hop : Hop())
                    .animation(MP.M.gated(MP.M.spring), value: on)
                    .frame(maxWidth: .infinity, minHeight: MPSize.minTouchKid)
                    .contentShape(Rectangle())
            }
            .buttonStyle(MPPressStyle())
            .accessibilityLabel(seat.accessibilityLabel
                                + (newFriendIDs.contains(seat.id) ? ", \(LittleCreationCopy.newFriendBadge)" : ""))
            .accessibilityAddTraits(on ? .isSelected : [])
        }
    }

    private var newBadge: some View {
        Text(LittleCreationCopy.newFriendBadge)
            .mpText(.footnote)
            .fontWeight(.bold)
            .foregroundStyle(MP.C.introInk)
            .dynamicTypeSize(.small)
            .padding(.horizontal, MP.S.x1)
            .background(MP.C.introStar, in: Capsule())
            .fixedSize()
            .rotationEffect(.degrees(7))
            .offset(x: MP.S.x2, y: -MP.S.x2)
            .accessibilityHidden(true)
    }
}

// MARK: - 2 · Ne yapalım?

struct CreationModePanel: View {
    let modes: [StoryMode]
    let emphasized: StoryMode?
    let readAllModes: Set<StoryMode>
    let chosen: StoryMode?
    let isShown: Bool
    let frames: CreationFrames
    let onChoose: (StoryMode) -> Void
    var onSurprise: (() -> Void)?

    var body: some View {
        PanelScroll {
            VStack(spacing: MP.S.x4) {
                ForEach(Array(modes.enumerated()), id: \.element) { i, mode in
                    card(mode)
                        .modifier(ChosenCard(isChosen: chosen == mode, recedes: chosen != nil && chosen != mode))
                        .modifier(PanelPop(shown: isShown, index: i))
                }
                if let onSurprise {
                    MPButton(title: "Bana sürpriz yap", systemImage: "wand.and.sparkles", kind: .secondary,
                             fullWidth: true, action: onSurprise)
                        .accessibilityHint("Bugünün masalını biz seçip yazalım.")
                        .modifier(PanelPop(shown: isShown, index: modes.count))
                }
            }
            .padding(.bottom, MP.S.x4)
        }
    }

    private func card(_ mode: StoryMode) -> some View {
        let on = chosen == mode
        return Button { onChoose(mode) } label: {
            HStack(spacing: MP.S.x4) {
                Image(decorative: mode.sceneAsset)
                    .resizable()
                    .scaledToFill()
                    .frame(width: MPSize.minTouchKid, height: MPSize.minTouchKid)
                    .clipShape(RoundedRectangle(cornerRadius: MP.R.sm, style: .continuous))
                    // Resim karttan kalktı, kitaba uçuyor: yeri boş kalır.
                    .opacity(on ? 0 : 1)
                    .background(MP.C.World.shine, in: RoundedRectangle(cornerRadius: MP.R.sm, style: .continuous))
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(CreationWorldView.space)) } action: {
                        frames.rects[mode.rawValue] = $0
                    }
                VStack(alignment: .leading, spacing: MP.S.x1 / 2) {
                    Text(LocalizedStringKey(mode.title)).mpText(.cardTitle)
                        .foregroundStyle(on ? MP.C.introPaper : MP.C.introInk)
                    if mode == emphasized {
                        Text("Bu akşam").mpText(.footnote)
                            .foregroundStyle(on ? MP.C.introPaper : MPColor.actionPrimary)
                    }
                    if readAllModes.contains(mode) {
                        Text(LocalizedStringKey(LittleCreationCopy.readAllNote)).mpText(.footnote)
                            .foregroundStyle(on ? MP.C.introPaper : MPColor.textSecondary)
                    }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(MP.S.x2)
            .frame(maxWidth: .infinity, minHeight: MPSize.choiceRowKid)
            .mpKidSurface(on ? MP.C.introPurple : mode.tone.soft, edge: on ? MP.C.introNight : mode.tone.edge)
            .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .accessibilityLabel([mode.title, mode == emphasized ? "bu akşam için önerilen" : nil,
                             readAllModes.contains(mode) ? LittleCreationCopy.readAllNote : nil]
            .compactMap { $0 }.joined(separator: ", "))
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

// MARK: - 3 · Konu

struct CreationTopicPanel: View {
    let mode: StoryMode
    let topics: [StoryTopicChoice]
    let lockedTopicIDs: Set<String>
    let chosen: TopicPick?
    let isShown: Bool
    let frames: CreationFrames
    let onChoose: (StoryTopicChoice?) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    private var perRow: Int { typeSize.isAccessibilitySize ? 1 : 3 }

    /// Karolar üçerli sıralarda; son sıra ortalanır.
    private var rows: [[StoryTopicChoice]] {
        stride(from: 0, to: topics.count, by: perRow).map { Array(topics[$0..<min($0 + perRow, topics.count)]) }
    }

    var body: some View {
        PanelScroll {
            VStack(spacing: MP.S.x3) {
                ForEach(Array(rows.enumerated()), id: \.offset) { r, row in
                    HStack(spacing: MP.S.x3) {
                        ForEach(Array(row.enumerated()), id: \.element.id) { c, topic in
                            tile(topic, index: r * perRow + c)
                                .containerRelativeFrame(.horizontal) { width, _ in
                                    let n = CGFloat(perRow)
                                    return max(0, (width - MP.S.x3 * (n - 1)) / n)
                                }
                        }
                    }
                }
                if topics.contains(where: { lockedTopicIDs.contains($0.id) }) {
                    Text("Kilitli olanlar şimdilik kapalı.")
                        .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                MPButton(title: "Fark etmez", systemImage: "sparkles", kind: .secondary, fullWidth: true) { onChoose(nil) }
                    .accessibilityLabel("Fark etmez, konuyu biz seçeriz")
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(CreationWorldView.space)) } action: {
                        frames.rects[TopicPick.any.key] = $0
                    }
                    .modifier(ChosenCard(isChosen: chosen == .any, recedes: chosen != nil && chosen != .any))
                    .modifier(PanelPop(shown: isShown, index: topics.count))
            }
            .padding(.bottom, MP.S.x4)
        }
    }

    private func tile(_ topic: StoryTopicChoice, index: Int) -> some View {
        let pick = TopicPick.topic(topic.id)
        let on = chosen == pick
        let locked = lockedTopicIDs.contains(topic.id)
        return Button { onChoose(topic) } label: {
            VStack(spacing: MP.S.x1) {
                MPIcon(locked ? "lock.fill" : topic.symbol, size: MP.G.xxl, weight: .semibold)
                    .foregroundStyle(mode.tone.deep)
                    .modifier(TopicSway(index: index, active: isShown && !locked && chosen == nil))
                    .opacity(on ? 0 : 1)
                    .accessibilityHidden(true)
                Text(LocalizedStringKey(topic.name)).mpText(.supporting).fontWeight(.bold)
                    .foregroundStyle(on ? MP.C.introPaper : MP.C.introInk)
                    .multilineTextAlignment(.center)
                    .modifier(TopicNameLines(free: typeSize.isAccessibilitySize))
                    .minimumScaleFactor(0.8)
            }
            .padding(MP.S.x2)
            .frame(maxWidth: .infinity, minHeight: MPSize.choiceRowKid + MP.S.x4)
            .mpKidSurface(on ? MP.C.introPurple : mode.tone.soft, edge: on ? MP.C.introNight : mode.tone.edge)
            .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .disabled(locked)
        .opacity(locked ? 0.45 : 1)
        .accessibilityLabel(locked ? "\(topic.name), şimdilik kapalı" : topic.name)
        .accessibilityAddTraits(on ? .isSelected : [])
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(CreationWorldView.space)) } action: {
            frames.rects[pick.key] = $0
        }
        .modifier(ChosenCard(isChosen: on, recedes: chosen != nil && !on))
        .modifier(PanelPop(shown: isShown, index: index))
    }
}

/// Konu adı iki satırlık yer tutar; en büyük yazılarda satır sınırı yok.
private struct TopicNameLines: ViewModifier {
    let free: Bool

    @ViewBuilder func body(content: Content) -> some View {
        if free { content.lineLimit(nil) } else { content.lineLimit(2, reservesSpace: true) }
    }
}

/// Konu simgesinin sakin sallanışı; komşular aynı anda sallanmaz.
private struct TopicSway: ViewModifier {
    let index: Int
    let active: Bool
    @State private var out = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .rotationEffect(.degrees(out ? 7 : (active && !reduceMotion ? -7 : 0)))
            .offset(y: out && index.isMultiple(of: 2) ? -MP.S.x1 / 2 : 0)
            .onChange(of: active, initial: true) { _, on in
                if on, !reduceMotion {
                    withAnimation(MP.M.idle.delay(Double(index) * 0.35)) { out = true }
                } else {
                    withAnimation(MP.M.base) { out = false }
                }
            }
    }
}
