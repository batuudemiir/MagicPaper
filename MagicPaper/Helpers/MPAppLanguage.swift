import Foundation

enum MPAppLanguage: String {
    case turkish = "tr"
    case english = "en"

    // İngilizce, arayüz ve içerik yayın kontrollerinden sonra açılır.
    static let releasedLanguages: Set<Self> = [.turkish]
    static let preferenceKey = "magicpaper.appLanguage"

    static func resolve(
        savedPreference: String,
        deviceLanguageTag: String?,
        releasedLanguages: Set<Self> = Self.releasedLanguages
    ) -> Self {
        if let preferred = Self(rawValue: savedPreference), releasedLanguages.contains(preferred) {
            return preferred
        }

        if let deviceLanguageTag,
           let code = Locale(identifier: deviceLanguageTag).language.languageCode?.identifier,
           let deviceLanguage = Self(rawValue: code),
           releasedLanguages.contains(deviceLanguage) {
            return deviceLanguage
        }

        return .turkish
    }

    var interfaceLocale: Locale {
        switch self {
        case .turkish: Locale(identifier: "tr_TR")
        case .english: Locale(identifier: "en")
        }
    }
}
