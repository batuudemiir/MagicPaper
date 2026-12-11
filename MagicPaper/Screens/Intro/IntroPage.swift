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
        let name: String
        let speed: CGFloat
        var glows = false
    }

    var layers: [Layer] {
        switch self {
        case .lamp: [.init(name: "intro_lamp_bg", speed: 0.2), .init(name: "intro_lamp_glow", speed: 0.9, glows: true)]
        case .hero: [
            .init(name: "intro_hero_bg", speed: 0.2), .init(name: "intro_hero_book", speed: 0.5),
            .init(name: "intro_hero_child", speed: 1.1)
        ]
        case .narrator: [
            .init(name: "intro_narrator_bg", speed: 0.2), .init(name: "intro_narrator_people", speed: 1.1),
            .init(name: "intro_narrator_glow", speed: 0.9, glows: true)
        ]
        case .forest: [
            .init(name: "intro_forest_bg", speed: 0.2), .init(name: "intro_forest_mid", speed: 0.5),
            .init(name: "intro_forest_friends", speed: 1.1), .init(name: "intro_forest_fg", speed: 0.9)
        ]
        case .welcome: []
        }
    }
}
