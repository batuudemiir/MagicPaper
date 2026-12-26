import SwiftUI

/// Tasarımdaki Ayarlar ekranının (03-SCREENS.md §13) tuttuğu tercihler.
/// Mevcut uygulamada karşılığı olmayan anahtarlar burada yeni oluşturulur;
/// okuma tercihleri okuyucuyla paylaşılır.
@MainActor
final class MPSettingsStore: ObservableObject {
    static let shared = MPSettingsStore()

    private let d = UserDefaults.standard

    @Published var readAloud: Bool { didSet { d.set(readAloud, forKey: K.readAloud) } }
    @Published var readSizeRaw: String { didSet { d.set(readSizeRaw, forKey: K.readSize) } }
    /// Ebeveyn yazı boyutunu kendisi seçti mi. Seçmediyse boyut çocuğun yaşından gelir.
    @Published var readSizeChosen: Bool { didSet { d.set(readSizeChosen, forKey: K.readSizeChosen) } }
    @Published var reminder: Bool { didSet { d.set(reminder, forKey: K.reminder) } }
    /// Hatırlatma ön sorusu soruldu mu (Faz 8: ilk masaldan sonra bir kez). Eski
    /// kurulumlarda kayıt yoksa soruldu sayılır: onlara ilk açılışta sorulmuştu.
    @Published var reminderAsked: Bool { didSet { d.set(reminderAsked, forKey: K.reminderAsked) } }
    /// Yıldızla süs alma (Faz 9). Kapalıyken yalnızca masal çıkartmaları kalır.
    @Published var collectionEnabled: Bool { didSet { d.set(collectionEnabled, forKey: K.collectionEnabled) } }
    /// 3-5 yaş için yarı fiyat (Faz 9); ebeveyn açar.
    @Published var easyPrices: Bool { didSet { d.set(easyPrices, forKey: K.easyPrices) } }
    /// Faz 11: okuyucuda 2-3 sayfada "Konuşalım" sorusu (ebeveyn dokunur). Varsayılan açık.
    @Published var talkPrompts: Bool { didSet { d.set(talkPrompts, forKey: K.talkPrompts) } }
    /// Masal bitince gelen kısa oyun (25 Aralık 2026). Varsayılan açık.
    @Published var storyGames: Bool { didSet { d.set(storyGames, forKey: K.storyGames) } }
    /// Faz 11: akşam sırası kartı (diş, pijama, masal, ışık). Varsayılan açık.
    @Published var bedtimeRoutine: Bool { didSet { d.set(bedtimeRoutine, forKey: K.bedtimeRoutine) } }
    @Published var screenLimit: Bool { didSet { d.set(screenLimit, forKey: K.screenLimit) } }
    /// Günlük okuma bütçesi, dakika. Ekrandaki "Günde 30 dakika" sabit bir
    /// metindi; artık seçilen değerin kendisi.
    @Published var screenLimitMinutes: Int { didSet { d.set(screenLimitMinutes, forKey: K.screenLimitMinutes) } }
    /// Birden çok çocuk varsa her birinin kendi süresi, dakika (24 Aralık 2026).
    /// Kaydı olmayan çocuk `screenLimitMinutes`'i kullanır.
    @Published var childLimits: [String: Int] { didSet { d.set(childLimits, forKey: K.childLimits) } }
    /// Hatırlatma saati. "Her akşam 20.30" da sabit bir metindi — çocuğu
    /// 19.30'da yatan bir evde işe yaramaz bir saat.
    @Published var reminderHour: Int { didSet { d.set(reminderHour, forKey: K.reminderHour) } }
    @Published var reminderMinute: Int { didSet { d.set(reminderMinute, forKey: K.reminderMinute) } }
    /// Sesli okuma hızı (24 · Okuma ayarları): yavaş, normal, hızlı.
    @Published var speechRateRaw: String { didSet { d.set(speechRateRaw, forKey: K.speechRate) } }
    /// Okuma teması kalıcı (FAZ 17): ertesi akşam aynı kâğıtla açılır.
    @Published var readThemeRaw: String { didSet { d.set(readThemeRaw, forKey: K.readTheme) } }
    /// Okuma ayarları, Kâğıt ve Yazı (21 Ekim 2026).
    @Published var paperGrain: Bool { didSet { d.set(paperGrain, forKey: K.paperGrain) } }
    /// Uyku saatinden sonra okuyucu seçilen kâğıt yerine Gece'yi kullanır.
    @Published var autoNight: Bool { didSet { d.set(autoNight, forKey: K.autoNight) } }
    /// Dinlerken sayfa kendi çevrilsin (25 Aralık 2026). Varsayılan açık.
    @Published var autoTurn: Bool { didSet { d.set(autoTurn, forKey: K.autoTurn) } }
    @Published var readSpacingRaw: String { didSet { d.set(readSpacingRaw, forKey: K.readSpacing) } }
    /// Kolay okuma: masal metninde harf arası açılır.
    @Published var easyReading: Bool { didSet { d.set(easyReading, forKey: K.easyReading) } }
    /// Uyku saati (31 · Güvenlik): bu saatten sonra uyku masalı öne çıkar.
    @Published var bedtime: Bool { didSet { d.set(bedtime, forKey: K.bedtime) } }
    @Published var bedtimeHour: Int { didSet { d.set(bedtimeHour, forKey: K.bedtimeHour) } }
    @Published var bedtimeMinute: Int { didSet { d.set(bedtimeMinute, forKey: K.bedtimeMinute) } }
    /// Dokunsal geri bildirim — okuyucudaki sayfa çevirme dokunuşu buna bakar.
    @Published var haptics: Bool { didSet { d.set(haptics, forKey: K.haptics) } }
    /// Kısa sesler (`MPSound`): masal sonu, sayfa, Ragi.
    @Published var sounds: Bool { didSet { d.set(sounds, forKey: K.sounds) } }
    /// "Kim okusun?" (FAZ 18): masalın ailenin sesiyle kaydı varsa o mu okusun.
    /// Kaydı olmayan sayfayı her zaman masal anlatıcısı okur.
    @Published var familyVoice: Bool { didSet { d.set(familyVoice, forKey: K.familyVoice) } }

    /// Anonim okuma olaylarının paylaşılması (FAZ 14). Gönderim FAZ 16'da;
    /// kapatmak bekleyen olayları da siler. Yerel öğrenme bundan bağımsız:
    /// çocuğun kendi okuma kaydı cihazdan hiç çıkmaz.
    @Published var shareUsageData: Bool {
        didSet {
            d.set(shareUsageData, forKey: K.shareUsageData)
            if !shareUsageData { ReadingEventQueue().eraseAll(); MPFunnel().discardPending() }
        }
    }

    private enum K {
        static let readAloud = "mp_readAloud"
        static let paperGrain = "mp_paperGrain"
        static let autoNight = "mp_autoNight"
        static let autoTurn = "mp_autoTurn"
        static let readSpacing = "mp_readSpacing"
        static let easyReading = "mp_easyReading"
        static let readSize = "mp_readSize"
        static let readSizeChosen = "mp_readSizeChosen"
        static let reminder = "mp_reminder"
        static let reminderAsked = "mp_reminderAsked"
        static let collectionEnabled = "mp_collectionEnabled"
        static let easyPrices = "mp_easyPrices"
        static let talkPrompts = "mp_talkPrompts"
        static let storyGames = "mp_storyGames"
        static let bedtimeRoutine = "mp_bedtimeRoutine"
        static let approve = "mp_approveBeforeShow"
        static let screenLimit = "mp_screenLimit"
        static let screenLimitMinutes = "mp_screenLimitMinutes"
        static let childLimits = "mp_childReadingLimits"
        static let reminderHour = "mp_reminderHour"
        static let reminderMinute = "mp_reminderMinute"
        static let haptics = "mp_haptics"
        static let sounds = "mp_sounds"
        static let familyVoice = "mp_familyVoice"
        static let shareUsageData = "mp_shareUsageData"
        static let seeded = "mp_settingsSeeded"
        static let bedtime = "mp_bedtime"
        static let speechRate = "mp_speechRate"
        static let readTheme = "mp_readTheme"
        static let bedtimeHour = "mp_bedtimeHour"
        static let bedtimeMinute = "mp_bedtimeMinute"
    }

    private init() {
        // Hatırlatma ve süre sınırı kapalı başlar. Sınır 24 Aralık 2026'ya kadar açık
        // geliyordu; ebeveyn koymadığı bir sınırla masalın yarım kaldığını görüyordu
        // (karar: Batuhan). Eski kurulumların seçimi değişmez.
        if !d.bool(forKey: K.seeded) {
            // Faz 14: varsayılan kapalı. İlk masal bittikten sonra sorulur (Faz 8).
            d.set(false, forKey: K.reminder)
            d.set(false, forKey: K.screenLimit)
            d.set(false, forKey: K.readAloud)
            d.set(MP.ReadSize.normal.rawValue, forKey: K.readSize)
            d.set(true, forKey: K.seeded)
        }
        readAloud = d.bool(forKey: K.readAloud)
        let storedSize = d.string(forKey: K.readSize) ?? MP.ReadSize.normal.rawValue
        readSizeRaw = storedSize
        // Eski kurulumlar: "Normal" dışında bir boyut kayıtlıysa ebeveyn onu seçmiştir.
        readSizeChosen = d.object(forKey: K.readSizeChosen) == nil
            ? storedSize != MP.ReadSize.normal.rawValue
            : d.bool(forKey: K.readSizeChosen)
        reminder = d.bool(forKey: K.reminder)
        reminderAsked = d.object(forKey: K.reminderAsked) == nil ? true : d.bool(forKey: K.reminderAsked)
        collectionEnabled = d.object(forKey: K.collectionEnabled) == nil ? true : d.bool(forKey: K.collectionEnabled)
        easyPrices = d.bool(forKey: K.easyPrices)
        talkPrompts = d.object(forKey: K.talkPrompts) == nil ? true : d.bool(forKey: K.talkPrompts)
        storyGames = d.object(forKey: K.storyGames) == nil ? true : d.bool(forKey: K.storyGames)
        bedtimeRoutine = d.object(forKey: K.bedtimeRoutine) == nil ? true : d.bool(forKey: K.bedtimeRoutine)
        // Masal onayı kaldırıldı (14 Kasım 2026): eski anahtar açık kalmışsa
        // gizli masallar rafa döner, anahtar da silinir.
        d.removeObject(forKey: K.approve)
        screenLimit = d.bool(forKey: K.screenLimit)
        // `seeded` bloğuna eklenemez: o blok yalnızca ilk kurulumda çalışır ve
        // mevcut kullanıcılarda bir daha çalışmaz, dolayısıyla oraya konan yeni
        // bir varsayılan onlara hiç ulaşmaz. Anahtarın yokluğu "açık" demektir.
        haptics = d.object(forKey: K.haptics) == nil ? true : d.bool(forKey: K.haptics)
        sounds = d.object(forKey: K.sounds) == nil ? true : d.bool(forKey: K.sounds)
        // Kayıt yapan aile bunu duymak ister: varsayılan açık.
        familyVoice = d.object(forKey: K.familyVoice) == nil ? true : d.bool(forKey: K.familyVoice)
        // Varsayılan açık (karar: 11 Aralık 2026, Batuhan; 10 Aralık'taki "kapalı"
        // önerisinin yerine, 6 Ekim kararına dönüş). Ebeveyn onay ekranı bunu açıkça
        // söyler ve oradan ya da Gizlilik ve veri'den kapatılır. Daha önce seçim
        // yapmış cihazların değeri korunur.
        shareUsageData = d.object(forKey: K.shareUsageData) == nil ? true : d.bool(forKey: K.shareUsageData)
        // Aynı sebeple `seeded` bloğunun dışında: bu üç değer ekranda zaten
        // yazılı olan sabitlerin (30 dakika, 20.30) yerini alıyor, yani
        // anahtarı olmayan bir kullanıcıda ekranın bugüne kadar söylediği şey
        // ne ise o.
        let storedLimit = d.integer(forKey: K.screenLimitMinutes)
        screenLimitMinutes = storedLimit > 0 ? storedLimit : 30
        childLimits = d.dictionary(forKey: K.childLimits) as? [String: Int] ?? [:]
        reminderHour = d.object(forKey: K.reminderHour) == nil ? 20 : d.integer(forKey: K.reminderHour)
        reminderMinute = d.object(forKey: K.reminderMinute) == nil ? 30 : d.integer(forKey: K.reminderMinute)
        // Uyku saati (FAZ 17): varsayılan açık, 20.30. Güvenlik ayarlarında
        // varsayılan en korumacı seçenek (teslimin notu).
        bedtime = d.object(forKey: K.bedtime) == nil ? true : d.bool(forKey: K.bedtime)
        speechRateRaw = d.string(forKey: K.speechRate) ?? MPSpeechRate.normal.rawValue
        readThemeRaw = d.string(forKey: K.readTheme) ?? MP.ReadTheme.light.rawValue
        paperGrain = d.object(forKey: K.paperGrain) == nil ? true : d.bool(forKey: K.paperGrain)
        autoNight = d.object(forKey: K.autoNight) == nil ? true : d.bool(forKey: K.autoNight)
        autoTurn = d.object(forKey: K.autoTurn) == nil ? true : d.bool(forKey: K.autoTurn)
        readSpacingRaw = d.string(forKey: K.readSpacing) ?? MP.ReadSpacing.normal.rawValue
        easyReading = d.bool(forKey: K.easyReading)
        bedtimeHour = d.object(forKey: K.bedtimeHour) == nil ? 20 : d.integer(forKey: K.bedtimeHour)
        bedtimeMinute = d.object(forKey: K.bedtimeMinute) == nil ? 30 : d.integer(forKey: K.bedtimeMinute)
    }

    /// Bu çocuğun günlük süresi, bugüne eklenen dakikalar hariç.
    func limitMinutes(for child: UUID?) -> Int {
        child.flatMap { childLimits[$0.uuidString] } ?? screenLimitMinutes
    }

    /// Tek çocukta genel değer değişir; sonradan eklenen kardeş onunla başlar.
    func setLimitMinutes(_ minutes: Int, for child: UUID, among children: Int) {
        if children > 1 {
            childLimits[child.uuidString] = minutes
        } else {
            childLimits = [:]
            screenLimitMinutes = minutes
        }
    }

    var speechRate: MPSpeechRate {
        get { MPSpeechRate(rawValue: speechRateRaw) ?? .normal }
        set { speechRateRaw = newValue.rawValue }
    }

    var readTheme: MP.ReadTheme {
        get { MP.ReadTheme(rawValue: readThemeRaw) ?? .light }
        set { readThemeRaw = newValue.rawValue }
    }

    var readSpacing: MP.ReadSpacing {
        get { MP.ReadSpacing(rawValue: readSpacingRaw) ?? .normal }
        set { readSpacingRaw = newValue.rawValue }
    }

    /// Okuyucunun şu an kullandığı kâğıt: uyku saatinde "Uyku saatinde Gece"
    /// açıksa Gece, değilse seçilen.
    func readingTheme(chosen: MP.ReadTheme, now: Date = Date()) -> MP.ReadTheme {
        autoNight && MPBedtime.isBedtime(settings: self, now: now) ? .night : chosen
    }

    var readSize: MP.ReadSize {
        get { MP.ReadSize(rawValue: readSizeRaw) ?? .normal }
        set { readSizeRaw = newValue.rawValue }
    }

    /// Okuyucunun açılacağı boyut: ebeveynin seçimi, yoksa çocuğun yaşına göre.
    func effectiveReadSize(forAge age: Int?) -> MP.ReadSize {
        readSizeChosen ? readSize : .standard(forAge: age)
    }

}


/// Sesli okuma hızı. Çocuğa okurken sistemin varsayılanı fazla hızlı.
enum MPSpeechRate: String, CaseIterable, Identifiable {
    case slow, normal, fast
    var id: String { rawValue }
    var label: String {
        switch self {
        case .slow:   return "Yavaş"
        case .normal: return "Normal"
        case .fast:   return "Hızlı"
        }
    }
    /// `AVSpeechUtteranceDefaultSpeechRate` çarpanı.
    var multiplier: Float {
        switch self {
        case .slow:   return 0.8
        case .normal: return 0.92
        case .fast:   return 1.04
        }
    }
}
