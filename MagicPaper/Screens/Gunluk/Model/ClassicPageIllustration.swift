import Foundation

/// Kişiselleştirilmemiş masalın metin sayfasına eşlenen sabit çizimi.
struct ClassicPageIllustration: Codable, Equatable {
    let asset: String
    let altText: String
    /// Varsa resim bütün sayfayı kaplar.
    var picture: StoryPagePicture? = nil
}
