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

    /// Fixed UI copy for UIKit bridges that do not inherit SwiftUI's locale.
    static func interfaceText(_ key: String, locale: Locale, bundle: Bundle = .main) -> String {
        guard let code = locale.language.languageCode?.identifier,
              let path = bundle.path(forResource: code, ofType: "lproj"),
              let localized = Bundle(path: path) else { return key }
        return localized.localizedString(forKey: key, value: key, table: nil)
    }

    /// Named UI interpolation; the child's name remains verbatim.
    static func interfaceFormat(_ key: String, locale: Locale, _ arguments: CVarArg...) -> String {
        String(format: interfaceText(key, locale: locale), locale: locale, arguments: arguments)
    }

    var interfaceLocale: Locale {
        switch self {
        case .turkish: Locale(identifier: "tr_TR")
        case .english: Locale(identifier: "en")
        }
    }
}
