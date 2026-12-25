import SwiftUI

/// Yıldız katının arması: markanın yıldızı ve kat numarası. Kat yoksa
/// (10 yıldızın altı) sönük yıldız.
struct MPStarLevelArt: View {
    let level: MPStarLevel?
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            Circle().fill(level == nil ? MPColor.lockedCircle : MPWorldTone.yellow.soft)
            Circle()
                .strokeBorder(MPColor.yellowText.opacity(level == nil ? 0 : 0.35),
                              style: StrokeStyle(lineWidth: 2, dash: [3, 3]))
                .padding(MPSpacing.xxs)
            MPStarMark(size: size * 0.5)
                .opacity(level == nil ? 0.4 : 1)
        }
        .frame(width: size, height: size)
        .overlay(alignment: .bottomTrailing) {
            if let level {
                Text("\(level.tier)")
                    .mpText(.footnote).fontWeight(.heavy).monospacedDigit()
                    .foregroundStyle(MPColor.yellowText)
                    .padding(.horizontal, MPSpacing.xs)
                    .background(MPWorldTone.yellow.soft, in: Capsule())
                    .overlay(Capsule().strokeBorder(MPColor.backgroundSurface, lineWidth: 2))
            }
        }
        .accessibilityHidden(true)
    }
}
