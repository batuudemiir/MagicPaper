import SwiftUI
import StoryEngine

// İlk açılışın akışı (karar: 23 Aralık 2026, Batuhan: onboarding v2). Saf mantık:
// hangi soru, hangi sırayla, hangi arkadaşlar. Görünüm `OnboardingView`.

/// Bir soru = tepenin bir durağı.
enum OnboardingStep: Int, CaseIterable, Identifiable {
    case greeting, name, age, friend

    var id: Int { rawValue }

    /// Sorulacak duraklar. "Önce masal" kapalıyken yalnız karşılama; arkadaş sorusu
    /// yalnız o yaşa birden çok arkadaşın masalı varsa.
    static func flow(storyFirst: Bool, asksFriend: Bool) -> [OnboardingStep] {
        guard storyFirst else { return [.greeting] }
        return asksFriend ? [.greeting, .name, .age, .friend] : [.greeting, .name, .age]
    }

    func next(in flow: [OnboardingStep]) -> OnboardingStep? {
        guard let i = flow.firstIndex(of: self), i + 1 < flow.count else { return nil }
        return flow[i + 1]
    }

    func previous(in flow: [OnboardingStep]) -> OnboardingStep? {
        guard let i = flow.firstIndex(of: self), i > 0 else { return nil }
        return flow[i - 1]
    }

    /// Çubuğun doluluğu; son çeyrek "Masal yazılıyor"a aittir.
    var progress: Double { Double(rawValue) * 0.25 }

    /// Tepenin en üst noktası, ekran yüksekliğine oran.
    var hillTop: CGFloat {
        switch self {
        case .greeting: 0.68
        case .name, .age: 0.388
        case .friend: 0.622
        }
    }

    func sky(friend: WorldFriend) -> Color {
        switch self {
        case .greeting: MP.C.introPurple
        case .name: MP.C.introYellow
        case .age: MP.C.World.lilac
        case .friend: friend.color
        }
    }

    var hill: Color { self == .greeting ? MP.C.introYellow : MP.C.World.hillPaper }

    /// Üst çubuktaki yazı ve simgenin rengi.
    var ink: Color { self == .greeting ? MP.C.introPaper : MP.C.introInk }
}

/// İlk masalın arkadaşı: yalnızca gerçekten yazılabilen seçenek sorulur.
@MainActor
enum FirstStoryFriends {
    /// Bu yaşa masal yazılabilen arkadaşlar, çarkın sırasıyla; "Masal yaz"daki tepeyle
    /// aynı liste, her yaşta (karar: 23 Aralık 2026, Batuhan). İkiden azsa seçim
    /// değildir: boş döner ve soru atlanır.
    static func offered(age: Int, source: any StoryChoiceSource) -> [WorldFriend] {
        let ids = Set(source.worldFriends(age: age).map(\.id))
        let friends = WorldFriend.allCases.filter { ids.contains($0.companionID) }
        return friends.count > 1 ? friends : []
    }

    /// Seçilen arkadaşla yazılabilen mod. Arkadaş seçilmediyse mod bugünkü gibi
    /// sürprizdir; sürpriz mod arkadaşa uymuyorsa arkadaşın ilk modu alınır.
    static func plan(companionID: String?, age: Int, recent: [StoryMode],
                     source: any StoryChoiceSource) throws -> (mode: StoryMode, companionID: String?) {
        let surprise = try source.resolveMode(strategy: .surprise, requested: nil, forAge: age, recent: recent)
        guard let companionID else { return (surprise, nil) }
        let modes = source.worldModes(forCompanionID: companionID, age: age)
        guard let first = modes.first else { return (surprise, nil) }
        return (modes.contains(surprise) ? surprise : first, companionID)
    }
}

/// İlk açılışın sözleri.
enum OnboardingCopy {
    /// Karşılamanın güven cümlesi: yalnızca doğru olanlar (Faz 8).
    static let trust = "Reklam yok, satın alma çocuğa kapalı. Masallar cihazda yazılır."
    static let haveAccount = "Hesabım var, giriş yap"
    static let start = "Başlayalım"
    static let next = "Devam"
    static let write = "Masalı yaz"

    static let hello = "Merhaba, ben Ragi."
    /// "Üç soru" değil: yazılabilen arkadaş yoksa üçüncü soru atlanır.
    static let promise = "Birkaç soru soracağım, cevaplarından bir masal yazılacak."
    /// "Önce masal" kapalıyken soru yok; uygulamanın ne olduğu söylenir.
    static let accountFirst = "Kahramanı çocuğun olan masallar. Her akşam yeniden yazılır, kitaplığında kalır."
    static let nameQuestion = "Masalın kahramanı kim? Adını yaz."
    static let nameSettled = "%@. Kapağa sığdı."
    static let ageQuestion = "%@ kaç yaşında?"
    static let ageSettled = "Cümleler %@ yaşa göre kurulacak."
    static let friendQuestion = "%@ yanına kim gelsin?"
    static let friendComes = "%@ gelsin"

    /// "Elif'in"; İngilizce arayüzde "Elif's".
    static func owned(_ name: String, locale: Locale) -> String {
        guard !name.isEmpty else { return "" }
        return locale.language.languageCode?.identifier == "en" ? name + "'s" : SeriesCopy.genitive(name)
    }

    static let all = [trust, haveAccount, start, next, write, hello, promise, accountFirst, nameQuestion,
                      nameSettled, ageQuestion, ageSettled, friendQuestion, friendComes]
}
