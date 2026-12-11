import SwiftUI

struct IntroLayerStack: View {
    let page: IntroPage
    let swipe: CGFloat
    let active: Bool
    let compact: Bool
    let reduceMotion: Bool
    var turningLamp = false

    var body: some View {
        let artwork = page.layers.map { ($0, UIImage(named: $0.name)) }
        GeometryReader { proxy in
            TimelineView(.animation(paused: reduceMotion || !active)) { timeline in
                let time = reduceMotion || !active ? 0 : timeline.date.timeIntervalSinceReferenceDate
                ZStack {
                    MPColor.backgroundKid
                    if artwork.first?.1 != nil {
                        ForEach(artwork, id: \.0.name) { layer, asset in
                            if let asset {
                                Image(uiImage: asset)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: proxy.size.width, height: proxy.size.height, alignment: .bottom)
                                    .scaleEffect(layer.glows && turningLamp ? 1.35 : 1)
                                    .opacity(layer.glows ? 0.875 + 0.125 * cos(time * 2 * .pi / 3) : 1)
                                    .offset(x: reduceMotion ? 0 : swipe * layer.speed + (layer.speed == 0.2 ? 8 * sin(time * 2 * .pi / 12) : 0))
                            }
                        }
                    } else {
                        MPIconTile(systemImage: page.symbol, size: compact ? 60 : 104)
                            .position(x: proxy.size.width / 2, y: proxy.size.height * 0.34)
                    }

                    if page == .forest, !reduceMotion, active, !compact {
                        Canvas { context, size in
                            for index in 0..<16 {
                                let x = Double((index * 61 + 23) % 101) / 101
                                let y = Double((index * 37 + 11) % 97) / 97
                                let glow = 0.45 + 0.3 * sin(time * 1.3 + Double(index))
                                let dot = CGRect(x: size.width * x + 5 * sin(time + Double(index)),
                                                 y: size.height * y * 0.55, width: 4, height: 4)
                                context.fill(Path(ellipseIn: dot), with: .color(MPWorldTone.sky.deep.opacity(glow)))
                            }
                        }
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct IntroSceneBand: View {
    var welcome = false
    var height: CGFloat = 220
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ZStack(alignment: .bottom) {
            GeometryReader { proxy in
                ZStack {
                    MPColor.backgroundKid
                    if let image = UIImage(named: welcome ? "onboarding_welcome_bg" : "onboarding_signin_bg") {
                        Image(uiImage: image)
                            .resizable().scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .bottom)
                            .clipped()
                    } else if !welcome {
                        MPIconTile(systemImage: "lamp.desk", tone: .sky, size: 64)
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
                .overlay(alignment: .bottomTrailing) {
                    if welcome {
                        MascotImage(mascot: .onBook, width: typeSize.isAccessibilitySize ? 80 : 160)
                            .padding(.trailing, MPSpacing.screenH)
                            .padding(.bottom, MPRadius.sheet)
                    }
                }
            }
            MPPaperLip(fill: MPColor.backgroundKid)
        }
        .frame(height: height)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
