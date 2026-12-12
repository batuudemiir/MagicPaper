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
        case .lamp: "Hoş geldin. Burası her akşam yeni bir masalın açıldığı yer."
        case .welcome: nil
        case .hero: "Adıyla, sevdikleriyle, kendi masalında."
        case .narrator: "Işığı kıs, yanına uzan. Bu akşamın on beş dakikası ikinizin."
        case .forest: "Beş küçük arkadaş, her akşam yeni bir patika."
        }
    }

    /// Anahtarın görünüm dilindeki çevirisi (başlık kelime kelime dizildiği için
    /// `Text`'e anahtar olarak verilemiyor). Kaynak dil Türkçe: çeviri yoksa anahtar döner.
    static func localized(_ key: String, locale: Locale) -> String {
        guard let code = locale.language.languageCode?.identifier,
              let path = Bundle.main.path(forResource: code, ofType: "lproj"),
              let bundle = Bundle(path: path) else { return key }
        return bundle.localizedString(forKey: key, value: key, table: nil)
    }

    /// Sahnedeki çıkartma çipleri: SF Symbol + kısa söz.
    static func chips(_ page: IntroPage) -> [(symbol: String, text: String)] {
        switch page {
        case .lamp: [("moon.stars.fill", "Uyku öncesi masallar")]
        case .hero: [("person.fill", "Adıyla"), ("heart.fill", "Sevdikleriyle")]
        case .narrator: [("book.fill", "Sen oku, o dinlesin")]
        case .forest, .welcome: []
        }
    }

    /// Ragi'nin konuşma balonu (yalnızca kahraman sayfası).
    static let heroBubble = "Bu akşam ne okuyalım?"
    /// Anlatıcı sayfasındaki yuvarlak etiket.
    static let minutes = "15 dk"
    /// Kahraman sayfasındaki kapakta sırayla yazılan örnek adlar ("…'in masalı" ekiyle uyumlu).
    static let sampleNames = ["Elif", "Deniz", "Emir"]
}
