import SwiftUI

@MainActor
enum IntroArt {
    private static let images: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 80 * 1024 * 1024
        return cache
    }()
    static let required = IntroPage.allCases.flatMap { $0.layers.map(\.name) }

    static func hasAll(_ exists: (String) -> Bool) -> Bool { required.allSatisfy(exists) }

    static func image(_ name: String) -> UIImage? {
        let key = name as NSString
        if let image = images.object(forKey: key) { return image }
        guard let source = UIImage(named: name) else { return nil }
        let ratio = min(1, 1160 / source.size.width, 2520 / source.size.height)
        let size = CGSize(width: source.size.width * ratio, height: source.size.height * ratio)
        let image = source.preparingThumbnail(of: size) ?? source
        let cost = image.cgImage.map { $0.bytesPerRow * $0.height } ?? 0
        images.setObject(image, forKey: key, cost: cost)
        return image
    }

    static func preload(after page: IntroPage) {
        guard let next = IntroPage(rawValue: page.rawValue + 1) else { return }
        for layer in next.layers { _ = image(layer.name) }
    }
}

struct IntroLayerStack: View {
    let page: IntroPage
    let tilt: CGFloat
    let active: Bool
    let compact: Bool
    let reduceMotion: Bool
    let paging: Bool
    let zoomingLamp: Bool
    @State private var entered: Date?

    var body: some View {
        let artwork = page.layers.map { ($0, IntroArt.image($0.name)) }
        GeometryReader { proxy in
            TimelineView(.animation(paused: reduceMotion || !active)) { timeline in
                let time = active && !reduceMotion ? timeline.date.timeIntervalSince(entered ?? timeline.date) : 12
                ZStack {
                    MPColor.backgroundKid
                    if artwork.first?.1 != nil {
                        ForEach(artwork, id: \.0.name) { layer, asset in
                            if let asset { paintedLayer(asset, layer: layer, size: proxy.size, time: time) }
                        }
                    } else {
                        #if DEBUG
                        MPIconTile(systemImage: page.symbol, size: compact ? 60 : 104)
                            .position(x: proxy.size.width / 2, y: proxy.size.height * 0.34)
                        #endif
                    }

                    if (page == .forest || page == .narrator) && !reduceMotion && active {
                        particles(time: time, forest: page == .forest)
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
                .scaleEffect(zoomingLamp && !reduceMotion ? 1.8 : 1, anchor: .init(x: 0.5, y: 0.185))
                .clipped()
            }
        }
        .onChange(of: active, initial: true) { _, value in
            if value && entered == nil { entered = .now }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func paintedLayer(_ asset: UIImage, layer: IntroPage.Layer, size: CGSize, time: Double) -> some View {
        let speed = layer.speed
        let parallax = paging && !reduceMotion
        let drift = tilt
        let background = speed == IntroPage.Layer.backgroundSpeed
        let child = layer.name == "intro_hero_child"
        let friends = layer.name == "intro_forest_friends"
        let front = layer.name == "intro_forest_fg"
        let people = layer.name == "intro_narrator_people"
        let entry = ease(time, start: 0.6, duration: 0.8)
        let early = ease(time, start: 0, duration: 0.6)
        let opacity: Double
        if reduceMotion {
            opacity = 1
        } else if layer.glows {
            opacity = entry * (0.92 + 0.07 * cos(time * 2 * .pi / 3))
        } else if child || friends {
            opacity = entry
        } else if page == .narrator && background {
            opacity = 0.6 + 0.4 * early
        } else {
            opacity = 1
        }
        let zoom: Double
        if reduceMotion { zoom = 1 }
        else if layer.glows && page == .lamp { zoom = 0.6 + 0.4 * entry }
        else if background && page == .hero {
            zoom = 1 + 0.08 * (1 - early) + 0.02 * (1 - cos(time * 2 * .pi / 12)) * early
        } else { zoom = 1 }
        let anchor = UnitPoint(x: 0.5, y: 0.185)
        let x = reduceMotion ? 0 : friends ? -24 * (1 - entry) + 3 * sin(time * 2 * .pi / 6) : 0
        let y = reduceMotion ? 0 : child ? 60 * (1 - entry) :
            front ? 20 * (1 - early) + 3 * sin(time * 2 * .pi / 5) :
            people ? sin(time * 2 * .pi / 4) : 0

        return Image(uiImage: asset)
            .resizable()
            .scaledToFill()
            .frame(width: size.width, height: size.height, alignment: .center)
            .scaleEffect(zoom, anchor: layer.glows && page == .lamp ? anchor : .center)
            .opacity(opacity)
            .offset(x: x, y: y)
            .visualEffect { content, geometry in
                let offset = parallax ? geometry.frame(in: .scrollView(axis: .horizontal)).minX : 0
                let shift = offset.isFinite ? offset * (speed - 1) : 0
                return content.offset(x: shift + drift * min(1, speed))
            }
    }

    private func ease(_ time: Double, start: Double, duration: Double) -> Double {
        let progress = max(0, min(1, (time - start) / duration))
        return progress * progress * (3 - 2 * progress)
    }

    private func particles(time: Double, forest: Bool) -> some View {
        Canvas { context, size in
            for index in 0..<(forest ? 20 : 11) {
                let x = Double((index * 61 + 23) % 101) / 101
                let y = Double((index * 37 + 11) % 97) / 97
                let glow = (0.35 + 0.25 * sin(time * 1.3 + Double(index))) * ease(time, start: 0.8, duration: 0.45)
                let width = forest ? 4.0 : 2.5
                let dot = CGRect(x: size.width * x + 5 * sin(time + Double(index)),
                                 y: size.height * (0.12 + y * 0.42), width: width, height: width)
                context.fill(Path(ellipseIn: dot), with: .color(MPWorldTone.yellow.deep.opacity(glow)))
            }
        }
    }
}

struct IntroSceneBand: View {
    var welcome = false
    var height: CGFloat = 220
    var coverTitle: String?
    var coverLit = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @State private var appeared = false

    var body: some View {
        ZStack(alignment: .bottom) {
            GeometryReader { proxy in
                ZStack {
                    MPColor.backgroundKid
                    if let image = UIImage(named: welcome ? "onboarding_welcome_bg" : "onboarding_signin_bg") {
                        Image(uiImage: image)
                            .resizable().scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .bottom)
                            .scaleEffect(welcome && !reduceMotion && !holdsStill && !appeared ? 1.04 : 1)
                            .clipped()
                    } else if !welcome {
                        MPIconTile(systemImage: "lamp.desk", tone: .sky, size: 64)
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
                .overlay(alignment: .bottomTrailing) {
                    if welcome {
                        MascotImage(mascot: .waving, width: typeSize.isAccessibilitySize ? 80 : 160)
                            .padding(.trailing, MPSpacing.screenH)
                            .padding(.bottom, MPRadius.sheet)
                    }
                }
                .overlay(alignment: .leading) {
                    if let coverTitle {
                        MPBookCover(art: .title(coverTitle, tone: .lav, modeSymbol: nil, worldSymbol: "leaf"),
                                    width: typeSize.isAccessibilitySize ? 46 : 75)
                            .overlay {
                                if coverLit { MPWorldTone.yellow.soft.opacity(0.22).clipShape(.rect(cornerRadius: MPRadius.md)) }
                            }
                            .padding(.leading, MPSpacing.xxxl)
                    }
                }
            }
            MPPaperLip(fill: MPColor.backgroundKid)
        }
        .frame(height: height)
        .task { withAnimation(MP.M.gated(MP.M.slow)) { appeared = true } }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
