import Foundation
import StoryEngine

/// Yaratma akışının kararları, görünümün dışında ve test edilebilir.
///
/// Akış (karar: 3 Ekim ve 7 Kasım 2026; konu adımı 19 Kasım 2026, Batuhan):
/// mod → konu (yalnızca konusu olan modda) → "Masalda kimler olsun?" → masal.
/// Çubuktan okumaya 3 dokunuş, sürprizle 2. "Bana sürpriz yap" yalnızca seçecek
/// bir şey varken; ana sayfada seçilen bir mod akışı doğrudan ikinci adımdan açar.
enum StoryCreationSteps {

    /// Akışın hangi adımdan açılacağı.
    enum Opening: Equatable {
        case mode
        case companion(StoryMode)
    }

    /// "İrem için ▾" satırı yalnızca seçilecek bir şey varken (7 Kasım 2026).
    ///
    /// Ayrı bir adım değil: çoğu masal açık çocuk içindir ve soru yalnızca
    /// değiştirmek isteyene dokunuş kazandırır. Tek çocuklu evde cevabı belli
    /// bir soru olurdu.
    static func showsChildPicker(profileCount: Int) -> Bool {
        profileCount >= 2
    }

    /// Adım noktalarının erişilebilirlik etiketleri. Tek yerden üretiliyor ki
    /// nokta sayısı ile ekran sayısı ayrışmasın. Konu adımı yalnızca modun
    /// konusu varken sayılır (uyku öncesinde yok).
    static func stepLabels(hasTopicStep: Bool) -> [String] {
        hasTopicStep ? ["Masal", "Konu", "Kimler"] : ["Masal", "Kimler"]
    }

    /// Konu adımının sorusu modun sorusunu sürdürür: "öğrenelim" dedikten sonra
    /// "neyi", "maceraya çıkalım" dedikten sonra "nereye".
    static func topicQuestion(for mode: StoryMode) -> String {
        switch mode {
        case .learning:  return "Neyi öğrenelim?"
        case .adventure: return "Nereye gidelim?"
        case .bedtime:   return "Masal neyle ilgili olsun?"
        }
    }

    /// "Bana sürpriz yap" en az iki kurulabilir mod varken görünür (K6). Tek
    /// mod kaldıysa sürprizin seçeceği bir şey yok.
    static func showsSurprise(availableModes: [StoryMode]) -> Bool {
        availableModes.count >= 2
    }

    /// Uyku saatinde öne çıkan mod (31 · Güvenlik, karar 15 Ekim 2026).
    ///
    /// Akşam yalnızca uyku masalı demek değil: üç mod da seçilebilir, Uyku
    /// öncesi ilk sırada ve vurgulu. Bu bantta kurulamıyorsa vurgu yok.
    static func emphasizedMode(_ available: [StoryMode], isBedtime: Bool) -> StoryMode? {
        isBedtime && available.contains(.bedtime) ? .bedtime : nil
    }

    /// "Bana sürpriz yap"ın modu, çocuğa göre (1 Aralık 2026).
    ///
    /// - Uyku saatinde uyku masalı: gece sürprizi sakin biter.
    /// - Yoksa son masallarda en az görülen modlar arasından (`StoryModeResolver`
    ///   ile aynı pencere ve ağırlık) çocuğun en çok sonuna kadar okuduğu mod,
    ///   tek başına öndeyse. Eşitlikte motorun kararı (`resolved`) kalır.
    static func surpriseMode(resolved: StoryMode, available: [StoryMode], recent: [StoryMode],
                             isBedtime: Bool, scores: [StoryMode: Int]) -> StoryMode {
        if isBedtime, available.contains(.bedtime) { return .bedtime }
        let window = Array(recent.prefix(StoryModeResolver.historyWindow))
        func weight(_ mode: StoryMode) -> Int {
            window.enumerated().reduce(0) { sum, entry in
                entry.element == mode ? sum + (StoryModeResolver.historyWindow - entry.offset) : sum
            }
        }
        let candidates = StoryMode.allCases.filter(available.contains)
        guard let lowest = candidates.map(weight).min() else { return resolved }
        let freshest = candidates.filter { weight($0) == lowest }
        guard freshest.count > 1, let best = freshest.map({ scores[$0, default: 0] }).max() else { return resolved }
        let leaders = freshest.filter { scores[$0, default: 0] == best }
        return leaders.count == 1 ? leaders[0] : resolved
    }

    /// Kurulabilir modlar, ekran sırasıyla (K5). Kurulamayan mod gösterilmez;
    /// öne çıkan mod varsa ilk sırada.
    static func shownModes(_ available: [StoryMode], emphasized: StoryMode? = nil) -> [StoryMode] {
        let ordered = StoryMode.displayOrder.filter(available.contains)
        guard let emphasized, ordered.contains(emphasized) else { return ordered }
        return [emphasized] + ordered.filter { $0 != emphasized }
    }

    // MARK: - Desteklenen yaş

    /// Bu yaş için masal yazılmış mı (C turu, 21 Ekim 2026).
    ///
    /// `authored` listesi katalogdan gelir, buradan değil: bu fonksiyon
    /// "3-6 destekleniyor" kuralını bilmez, yalnızca verilen listeye bakar.
    /// Böylece 7-8 için ilk masal yazıldığında değişecek bir satır kalmıyor.
    ///
    /// Liste boşsa `true` döner. Katalog okunamadığında çocuğa "senin yaşın
    /// için masal yok" demek yanlış olur: hata içerikte değil yüklemede, ve o
    /// hatanın kendi ekranı var.
    static func supportsAge(_ age: Int, authored: [AgeBand]) -> Bool {
        authored.isEmpty || authored.contains(AgeBandResolver.band(forAge: age))
    }

    /// Masal yazılabilecek **başka** çocuklar, verilen çocuk dışında.
    ///
    /// Açıklama ekranı yalnızca bunlar varken "başka bir çocuk seç" diyebilir;
    /// yoksa teklif edilecek bir şey yok ve ekran yalnızca açıklar.
    static func supportedAlternatives(
        to childID: UUID, among profiles: [UserProfile], authored: [AgeBand]
    ) -> [UserProfile] {
        profiles.filter { $0.id != childID && supportsAge($0.age, authored: authored) }
    }

    // MARK: - Açılış

    /// Ana sayfadan bir modla gelindiyse ikinci adım, yoksa birinci.
    ///
    /// Preset bu çocuğun bandında kurulamıyorsa (profil değişti, ya da başka
    /// bir çağıran kurulamayan bir mod verdi) akış birinci adımdan açılır:
    /// seçildiğinde hiçbir şey üretemeyecek bir mod sessizce geçirilmez.
    ///
    /// Preset ile açılış fikir adımını bayrak açıkken de atlar. Bu bilinçli:
    /// ebeveyn ana sayfada kararını verdi ve kart "Masalda kimler olsun?"
    /// adımına söz veriyor.
    static func openingPhase(preset: StoryMode?, available: [StoryMode]) -> Opening {
        guard let preset, available.contains(preset) else { return .mode }
        return .companion(preset)
    }

    // MARK: - Okul öncesi: önce arkadaş (26 Kasım 2026, Batuhan K1-K4)

    /// Okul öncesi ızgarasının sabit sırası. Son seçilen öne alınmaz: çocuk
    /// arkadaşını yerinden tanır (`cocuk-akisi-is-tanimi.md`).
    static let littleFriendOrder = [
        "companion_hedgehog_pilot_001",  // Kestane
        "companion_bear_001",            // Böğürtlen
        "companion_fox_pilot_001",       // Tarçın
        "companion_owl_pilot_001",       // Yıldız
        "companion_city_cat_001",        // Simit
    ]

    /// Beş arkadaş ızgarası en çok beş arkadaş + Sürpriz: altı karo.
    static let littleFriendLimit = 5

    /// Kaynağın verdiği arkadaşlar, ızgaranın sabit sırasıyla; sırada olmayan
    /// (olmaması gerekir) sona, geldiği sırayla.
    static func orderedLittleFriends(_ friends: [CompanionChoice]) -> [CompanionChoice] {
        func rank(_ id: String) -> Int { littleFriendOrder.firstIndex(of: id) ?? littleFriendOrder.count }
        return Array(friends.enumerated()
            .sorted { (rank($0.element.id), $0.offset) < (rank($1.element.id), $1.offset) }
            .map(\.element)
            .prefix(littleFriendLimit))
    }

    /// Akış tepe dünyasında mı açılır? Her yaşta (karar: 23 Aralık 2026,
    /// Batuhan), beşliden en az biri bu çocuğa yazılabildiği sürece.
    static func usesWorld(friends: [CompanionChoice]) -> Bool { !friends.isEmpty }

    /// "Kim gelsin?"te yüz sıraları: yediye kadar tek sıra, fazlası beşer beşer.
    /// Beş arkadaş hep ilk sıradadır, Masal ailem altında.
    static func faceRows(count: Int) -> [Range<Int>] {
        guard count > 7 else { return [0..<count] }
        return stride(from: 0, to: count, by: littleFriendLimit).map { $0..<min($0 + littleFriendLimit, count) }
    }

    /// Dünyada bir türün yanında özel günler: konulardan önce gelirler.
    static func worldTopics(occasions: [SpecialDayKind], topics: [StoryTopicChoice]) -> [StoryTopicChoice] {
        occasions.map { StoryTopicChoice(id: $0.occasionID, name: $0.title, symbol: $0.symbol) } + topics
    }

    /// Arkadaş ve mod seçimi. Uygun konuları akış seçilen moda göre açar.
    struct LittlePath: Equatable {
        enum Step: Equatable { case friend, mode }
        /// Bir dokunuşun sonucu: bir adım göster, masalı yaz ya da akışı kapat.
        enum Outcome: Equatable { case show(Step), begin, close }

        private(set) var step: Step = .friend
        /// `nil`: Sürpriz.
        private(set) var companionID: String?
        private(set) var mode: StoryMode?
        /// Ana sayfada seçilmiş tür: "ne yapalım?" sorulmaz.
        let presetMode: StoryMode?

        /// - Parameter friendID: ana sayfada seçilmiş arkadaş: yol türden başlar.
        init(presetMode: StoryMode? = nil, friendID: String? = nil) {
            self.presetMode = presetMode
            guard let friendID, presetMode == nil else { return }
            companionID = friendID
            step = .mode
        }

        /// Adım çizgilerinin etiketleri.
        var labels: [String] { presetMode == nil ? ["Kim", "Masal"] : ["Kim"] }

        var stepIndex: Int {
            switch step {
            case .friend: return 0
            case .mode:   return 1
            }
        }

        /// Arkadaşa (ya da Sürpriz'e) dokunuş: sıradaki soru mod, zaten seçilmediyse.
        mutating func chooseFriend(_ id: String?) -> Outcome {
            if id != companionID { mode = nil }
            companionID = id
            if let presetMode { return chooseMode(presetMode) }
            step = .mode
            return .show(step)
        }

        mutating func chooseMode(_ chosen: StoryMode) -> Outcome {
            mode = chosen
            return .begin
        }

        /// Geri seçimleri korur; ilk adımda akışı kapatır.
        mutating func back() -> Outcome {
            switch step {
            case .friend: return .close
            case .mode:   step = .friend
            }
            return .show(step)
        }
    }
}
