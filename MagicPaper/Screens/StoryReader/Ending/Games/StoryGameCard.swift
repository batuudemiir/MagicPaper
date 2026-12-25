import SwiftUI

/// "Sıra sende": kazanılanların altında, ana düğmenin üstünde. İsteğe bağlı.
struct StoryGameCard: View {
    let game: StoryGame
    let action: () -> Void

    @State private var art: UIImage?
    @Environment(\.dynamicTypeSize) private var typeSize

    private var artName: String {
        switch game {
        case .sign: "game_plank_arrow_r1"
        case .drop: "v4_green_leaf_r1"
        default: "mp-story-spot-paper-kite-r1"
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
        .task { art = await StoryGameArt.load([artName], side: 160)[artName] }
    }

    private var picture: some View {
        ZStack {
            Circle().fill(MP.C.introPaper)
            if let art {
                Image(uiImage: art).resizable().scaledToFit()
                    // Ok uçlu tahta tepside ters durur; kartta düz görünür.
                    .scaleEffect(x: game == .sign ? -1 : 1)
                    .padding(MP.S.x2)
            }
        }
        .frame(width: MP.S.tapMin, height: MP.S.tapMin)
    }
}
