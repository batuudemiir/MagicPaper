import SwiftUI

enum IntroCopy {
    static let welcome = "Adını yaz, ilk masalı birlikte okuyalım."
    static let skip = "Atla"
    static let next = "Devam"
    static let begin = "Başlayalım"

    static func title(_ page: IntroPage) -> String {
        switch page {
        case .lamp: "Bir varmış, bir yokmuş…"
        case .hero: "Kahramanı o."
        case .narrator: "Anlatıcısı sen."
        case .forest: "Fısıldayan Orman'da beş arkadaş bekliyor."
        case .welcome: welcome
        }
    }

    static func body(_ page: IntroPage) -> String? {
        switch page {
        case .lamp, .welcome: nil
        case .hero: "Her masal çocuğunun adıyla yazılır ve kitaplığında kalır."
        case .narrator: "Bu akşamın on beş dakikası ikinizin. Reklam yok, satın alma çocuğa kapalı."
        case .forest: "Her masalda biri çocuğuna yol arkadaşı olur."
        }
    }
}
