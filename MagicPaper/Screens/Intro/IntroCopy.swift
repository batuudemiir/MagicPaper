import SwiftUI

enum IntroCopy {
    static let welcome = "Kahramanımızın adı ne?"

    static func greeting(at date: Date, bedtime: Bool, calendar: Calendar = .current) -> String {
        if bedtime { return "İyi geceler, hoş geldin." }
        switch HomeScenePhase.at(date, calendar: calendar) {
        case .sabah: return "Günaydın, hoş geldin."
        case .gunduz: return "Merhaba, hoş geldin."
        case .aksam, .gece: return "İyi akşamlar, hoş geldin."
        }
    }
    static let skip = "Atla"
    static let next = "Devam"
    static let start = "Başlayalım"

    static func title(_ page: IntroPage) -> String {
        switch page {
        case .lamp: "Bir varmış, bir yokmuş…"
        case .hero: "Kahramanı o."
        case .narrator: "Anlatıcısı sen."
        case .forest: "Fısıldayan Orman sizi bekliyor."
        case .welcome: welcome
        }
    }

    static func body(_ page: IntroPage) -> String? {
        switch page {
        case .lamp: "Hoş geldin."
        case .welcome: nil
        case .hero: "Adıyla, sevdikleriyle, kendi masalında."
        case .narrator: "Işığı kıs, yanına uzan. Bu akşamın on beş dakikası ikinizin."
        case .forest: "Beş küçük arkadaş, her akşam yeni bir patika."
        }
    }
}
