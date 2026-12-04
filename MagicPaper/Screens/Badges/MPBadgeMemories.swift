import Foundation

/// "Masal anıları" (rozet planı 4.3): Duolingo'nun kişisel rekorlarının sakin
/// karşılığı. Rekor ve sayı değil, kapakla bir anı: ilk masal, en çok okunan
/// masal, en sık gidilen yer, en yakın yol arkadaşı. Rozet değildir, sayılmaz.
struct MPBadgeMemory: Identifiable, Equatable {
    enum Kind: String { case firstStory, mostRead, favoritePlace, closestFriend }
    let kind: Kind
    /// Gösterilen ad: masalın başlığı, yerin ya da dostun adı.
    let value: String
    var id: String { kind.rawValue }

    var title: String {
        switch kind {
        case .firstStory:    return "İlk masalın"
        case .mostRead:      return "En çok okuduğun masal"
        case .favoritePlace: return "En sık gittiğin yer"
        case .closestFriend: return "En yakın yol arkadaşın"
        }
    }

    var icon: String {
        switch kind {
        case .firstStory:    return "sparkles"
        case .mostRead:      return "heart"
        case .favoritePlace: return "map"
        case .closestFriend: return "pawprint"
        }
    }

    var tone: MPWorldTone {
        switch kind {
        case .firstStory:    return .lav
        case .mostRead:      return .pink
        case .favoritePlace: return .mint
        case .closestFriend: return .peach
        }
    }
}

enum MPBadgeMemories {

    /// Defterden ve çocuğun kitaplığından anılar. Bilgisi olmayan anı çıkmaz;
    /// masal silindiyse başlığı bilinmez, o anı da çıkmaz.
    static func build(ledger: MPBadgeLedger, stories: [Story],
                      placeName: (String) -> String?,
                      companionName: (String) -> String?) -> [MPBadgeMemory] {
        let byID = Dictionary(stories.map { ($0.id.uuidString, $0) }, uniquingKeysWith: { a, _ in a })
        let finished = ledger.finished.compactMap { byID[$0] }
        var out: [MPBadgeMemory] = []

        // İlk masal: okunduğu ilk gün en erken olan; gün bilinmiyorsa masalın kendi tarihi.
        let firstDay: (Story) -> String = { story in
            ledger.finishDays[story.id.uuidString]?.min()
                ?? MPBadgeDay.key(for: story.lastReadAt ?? story.createdAt)
        }
        if let first = finished.min(by: { (firstDay($0), $0.id.uuidString) < (firstDay($1), $1.id.uuidString) }) {
            out.append(MPBadgeMemory(kind: .firstStory, value: first.title))
        }

        // En çok okunan: en az iki ayrı günde okunmuş olmalı, yoksa anı değil.
        let reads = finished.map { ($0, ledger.finishDays[$0.id.uuidString]?.count ?? 1) }
        if let most = reads.filter({ $0.1 >= 2 })
            .max(by: { ($0.1, $1.0.id.uuidString) < ($1.1, $0.0.id.uuidString) }) {
            out.append(MPBadgeMemory(kind: .mostRead, value: most.0.title))
        }

        if let id = mostFrequent(finished.compactMap { $0.origin?.settingID }), let place = placeName(id) {
            out.append(MPBadgeMemory(kind: .favoritePlace, value: place))
        }
        if let id = mostFrequent(finished.compactMap { $0.origin?.companionID }), let friend = companionName(id) {
            out.append(MPBadgeMemory(kind: .closestFriend, value: friend))
        }
        return out
    }

    /// En sık geçen kimlik; eşitlikte sözlük sırasıyla ilki (her açılışta aynı).
    static func mostFrequent(_ ids: [String]) -> String? {
        let counts = Dictionary(ids.filter { !$0.isEmpty }.map { ($0, 1) }, uniquingKeysWith: +)
        return counts.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key
    }
}

/// Rozet ekranlarının tarih ve cümleleri.
enum MPBadgeCopy {
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "d MMMM"
        return f
    }()

    /// "12 Kasım tarihinde kazandın."
    static func earnedLine(_ date: Date, locale: Locale = Locale(identifier: "tr_TR")) -> String {
        MPAppLanguage.interfaceFormat("%@ tarihinde kazandın.", locale: locale, dateText(date, locale: locale))
    }

    static func reachedLine(_ date: Date, locale: Locale = Locale(identifier: "tr_TR")) -> String {
        MPAppLanguage.interfaceFormat("%@ tarihinde ulaştın.", locale: locale, dateText(date, locale: locale))
    }

    private static func dateText(_ date: Date, locale: Locale) -> String {
        if locale.language.languageCode?.identifier == "tr" { return formatter.string(from: date) }
        let localized = DateFormatter()
        localized.locale = locale
        localized.setLocalizedDateFormatFromTemplate("MMMMd")
        return localized.string(from: date)
    }

    /// Tam ekran anın başlığı: kat önce, sonra ilk rozet.
    static func momentHeadline(badge: MPBadge?, level: MPStarLevel?, locale: Locale = Locale(identifier: "tr_TR")) -> String {
        if let level { return MPAppLanguage.interfaceFormat("Yıldızın %@ oldu!", locale: locale, MPAppLanguage.interfaceText(level.title, locale: locale)) }
        guard let badge else { return "" }
        if badge.family.isTiered, badge.tier > 1 { return MPAppLanguage.interfaceFormat("%@ rozetin büyüdü!", locale: locale, MPAppLanguage.interfaceText(badge.family.title, locale: locale)) }
        return MPAppLanguage.interfaceFormat("Yeni rozet: %@!", locale: locale, MPAppLanguage.interfaceText(badge.title, locale: locale))
    }

    /// Başlığın altındaki tek satır (kademeli rozetin katı); yoksa nil.
    static func momentDetail(badge: MPBadge?, level: MPStarLevel?, locale: Locale = Locale(identifier: "tr_TR")) -> String? {
        if level != nil, let badge { return MPAppLanguage.interfaceFormat("Yeni rozet: %@", locale: locale, MPAppLanguage.interfaceText(badge.title, locale: locale)) }
        guard let badge, badge.family.isTiered, badge.tier > 1 else { return nil }
        return MPAppLanguage.interfaceText(badge.title, locale: locale)
    }

    /// Ana sayfa selamının üst satırı, bir kez; arkasından çocuğun adı gelir.
    static func homeNote(_ awards: MPBadgeAwards) -> String {
        if let level = awards.starLevels.last { return "Yıldızın \(level.title) oldu," }
        return "Yeni bir rozet buldun,"
    }

    /// Sayfanın Ragi cümlesi: kazanılanı söyler, "az kaldı" demez (ilke 7).
    static func greeting(earned: Int) -> String {
        earned == 0
            ? "Masal okudukça rozetlerin burada toplanır."
            : "Her rozet bir masaldan geldi. Dokun, hangisi olduğunu anlatayım."
    }
}
