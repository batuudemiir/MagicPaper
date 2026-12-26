import SwiftUI

/// "Sıra sende": kazanılanların altında, ana düğmenin üstünde. İsteğe bağlı.
struct StoryGameCard: View {
    let game: StoryGame
    let action: () -> Void

    @State private var art: UIImage?
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Karttaki çizim; `nil`: kelebek kodda çizilir.
    static func artName(_ game: StoryGame) -> String? {
        switch game {
        case .sign: "game_plank_arrow_r1"
        case .drop: "v4_green_leaf_r1"
        case .twoSides: "v4_l2_kivrik_yaprak_arka_r1"
        case .steps, .syllables: "v4_round_stopping_stone_r1"
        case .retrace: "v4_leaflike_handkerchief_r1"
        case .bells: "mp-story-spot-silver-bell-r1"
        case .shadow: "mp-story-spot-old-lantern-r1"
        case .sharing: "v4_blackberry_fruit_r1"
        case .butterfly: nil
        case .order, .paperStage, .blanket, .stars: "mp-story-spot-paper-kite-r1"
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: MPSpacing.md) {
                // En büyük yazıda yer sözcüklerindir.
                if !typeSize.isAccessibilitySize { picture }
                VStack(alignment: .leading, spacing: 0) {
                    Text(LocalizedStringKey(StoryGameCopy.cardTitle)).mpText(.section).foregroundStyle(MP.C.introInk)
                    Text(LocalizedStringKey(StoryGameCopy.cardDetail(game))).mpText(.supporting)
                        .foregroundStyle(MP.ReadTheme.cream.muted)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                MPIcon("chevron.right", size: MP.G.md, weight: .bold).foregroundStyle(MP.C.introInk)
            }
            .padding(.horizontal, MPSpacing.md)
            .padding(.vertical, MPSpacing.sm)
            .frame(maxWidth: .infinity, minHeight: MPSize.choiceRowKid)
            .background(MP.C.introLilac, in: RoundedRectangle(cornerRadius: MP.R.button, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(MPChunkyPressStyle(edge: MP.C.World.edgeOff))
        .padding(.bottom, MP.S.x1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(LocalizedStringKey(StoryGameCopy.cardTitle)) + Text(verbatim: ": ")
            + Text(LocalizedStringKey(StoryGameCopy.cardDetail(game))))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("story-game-card")
        .task { if let name = Self.artName(game) { art = await StoryGameArt.load([name], side: 160)[name] } }
    }

    private var picture: some View {
        ZStack {
            Circle().fill(MP.C.introPaper)
            if game == .butterfly {
                PaperButterfly(strokes: [], unit: MP.S.tapMin * 0.8 / PaperButterfly.size.width, fold: 1, flap: 1)
            } else if let art {
                Image(uiImage: art).resizable().scaledToFit()
                    // Ok uçlu tahta tepside ters durur; kartta düz görünür.
                    .scaleEffect(x: game == .sign ? -1 : 1)
                    .padding(MP.S.x2)
            }
        }
        .frame(width: MP.S.tapMin, height: MP.S.tapMin)
    }
}
