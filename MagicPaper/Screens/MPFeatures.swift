import Foundation
import UIKit

/// Lansmanda kapalı tutulan, kodu duran özellikler.
///
/// Uyku modu (26 · kararan ekran, süre, sesli oturum, Live Activity, Siri
/// "Uyku modu") v2'de çıkar (karar 15 Ekim 2026,
/// `docs/UYKU_MODU_V2_PLANI.md`). Kapalıyken giriş noktaları gizlenir:
/// Ana sayfanın akşam kartı uyku masalı penceresini açar, masal sonu
/// "İyi geceler" okuyucuyu kapatır, `magicpaper://sleep` bu akşamın
/// masalına düşer.
enum MPFeatures {
    /// Renkli tanıtım sayfaları (12 Aralık 2026): kodla çizildiği için görsel
    /// beklemez, her yapılandırmada açık.
    static let animatedIntro = true

    /// Faz 11 (11 Kasım 2026, `docs/VIZYON_PLANI.md`): uyku kapısı açıldı.
    /// 26 Kasım 2026 (Batuhan): yeniden kapalı. Uyku modu masalı cihazın
    /// anlatıcısıyla okuyor ve ses robot gibi; stüdyo seslendirmesi gelene
    /// kadar giriş noktaları gizli. Kod duruyor: sesler hazır olunca
    /// `sleepModeVoiceReady` açılır, imzalı akış (`MPRemoteFlags`) yine kapatabilir.
    ///
    /// 3 Aralık 2026: sesli özelliklerin hepsi Release'te kapalı olduğu için
    /// `Info.plist` `UIBackgroundModes` içinden `audio`, gizlilik manifestinden
    /// `NSPrivacyCollectedDataTypeAudioData` çıkarıldı (App Review 2.5.4: gerekçesiz
    /// arka plan sesi). Uyku modu, cihaz anlatıcısı ya da "Kendi sesin" açılırken
    /// ikisi de geri eklenir; App Store Connect'teki gizlilik etiketi de.
    static let sleepModeVoiceReady = false

    /// Cihazın anlatıcısıyla sesli okuma (okuyucuda "Sesli oku", kapakta
    /// "Ragi okusun", kelime kartında dinle, ayarlarda "Sesli okuma").
    /// Kayıt varsa önce o çalar. Diğer sayfalarda cihazın sesi kullanılır.
    static let deviceNarration = true
    static var sleepMode: Bool {
        sleepModeVoiceReady && MPRemoteFlags.value(.sleepMode, default: true)
    }

    /// "Önce masal" (onboarding 2): ilk masal hesaptan önce.
    /// Karar (15 Aralık 2026, Batuhan): Xcode (Debug) ve TestFlight'ta açık; App Store
    /// sürümünde avukat onayına kadar kapalı, yalnızca imzalı uzak bayrak açabilir.
    static var storyBeforeAccount: Bool {
        #if DEBUG
        let arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        let value = arguments["mpStudyStoryFirst"] as? String
        if value == "YES" { return true }
        if value == "NO" { return false }
        return true
        #else
        if isTestFlight { return true }
        return MPRemoteFlags.value(.storyBeforeAccount, default: false)
        #endif
    }

    /// TestFlight kurulumu ya da Mac'ten kurulan hızlı sürüm (`StoryRuntimeFlags.currentChannel`).
    static var isTestFlight: Bool {
        StoryRuntimeFlags.currentChannel == .testFlight
    }
}

/// Uzaktan bayraklar (Faz 6): imzalı içerik akışından (`ContentFeed.flags`) gelir,
/// imza doğrulanmadan hiçbiri okunmaz. Yalnızca burada adı olan bayrak geçerli;
/// akış yeni bir ad getirse bile uygulama onu yok sayar. Akış yoksa varsayılan.
enum MPRemoteFlags {
    enum Flag: String, CaseIterable {
        case sleepMode
        /// Huni olaylarının gönderimi (Faz 6). Gizlilik politikası ve onay metni huniyi
        /// anlatana kadar kapalı; olaylar o zamana kadar yalnızca cihazda bekler.
        case funnelUpload
        /// "Önce masal" (Faz 8): ilk masal girişten önce. Hukuk onayına kadar kapalı.
        case storyBeforeAccount
        /// Masal sonundaki oyun: sorun çıkarsa güncelleme beklemeden kapanır. Varsayılan açık.
        case storyGames
    }

    private static let key = "mp_remoteFlags"

    static func value(_ flag: Flag, default fallback: Bool, defaults: UserDefaults = .standard) -> Bool {
        (defaults.dictionary(forKey: key) as? [String: Bool])?[flag.rawValue] ?? fallback
    }

    static func save(_ flags: [String: Bool]?, defaults: UserDefaults = .standard) {
        let known = Set(Flag.allCases.map(\.rawValue))
        defaults.set((flags ?? [:]).filter { known.contains($0.key) }, forKey: key)
    }
}
