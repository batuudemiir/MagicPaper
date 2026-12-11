import SwiftUI

enum IntroPage: Int, CaseIterable, Identifiable {
    case lamp, hero, narrator, forest, welcome

    var id: Int { rawValue }

    var symbol: String {
        switch self {
        case .lamp: "lamp.desk"
        case .hero, .welcome: "book"
        case .narrator: "person.2"
        case .forest: "leaf"
        }
    }

    struct Layer {
        static let backgroundSpeed: CGFloat = 0.3
        let name: String
        let speed: CGFloat
        var glows = false
    }

    var layers: [Layer] {
        switch self {
        case .lamp: [.init(name: "intro_lamp_bg", speed: Layer.backgroundSpeed), .init(name: "intro_lamp_glow", speed: 0.9, glows: true)]
        case .hero: [
            .init(name: "intro_hero_bg", speed: Layer.backgroundSpeed), .init(name: "intro_hero_book", speed: 0.6),
            .init(name: "intro_hero_child", speed: 1.0)
        ]
        case .narrator: [
            .init(name: "intro_narrator_bg", speed: Layer.backgroundSpeed), .init(name: "intro_narrator_people", speed: 1.0),
            .init(name: "intro_narrator_glow", speed: 0.9, glows: true)
        ]
        case .forest: [
            .init(name: "intro_forest_bg", speed: Layer.backgroundSpeed), .init(name: "intro_forest_mid", speed: 0.6),
            .init(name: "intro_forest_friends", speed: 1.0), .init(name: "intro_forest_fg", speed: 1.3)
        ]
        case .welcome: []
        }
    }
}
