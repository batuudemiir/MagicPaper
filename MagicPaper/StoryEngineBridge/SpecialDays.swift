import Foundation
import StoryEngine

/// Özel günler (E6, 17 Kasım 2026): doğum günü, okulun ilk günü, yeni kardeş,
/// ilk düşen diş.
///
/// Kayıt yapılandırılmıştır: tür, isteğe bağlı gün, yeni kardeş için isteğe
/// bağlı olarak çocuğun Masal ailem'indeki bir kardeşin kimliği. Serbest metin
/// yok, ad yazdırılmaz. Yalnızca cihazda, profil başına; hesapla eşitlenmez.
/// Log'a tür dışında hiçbir şey düşmez.
///
/// 26 Aralık 2026'dan beri dört de takvim günü var: Dünya Masal Günü, 23 Nisan,
/// yaz tatili ve okula dönüş. Bunları ebeveyn eklemez, tarihleri gelince
/// kendiliğinden görünür (`CalendarDays`), hiçbir yerde saklanmaz.
enum SpecialDayKind: String, Codable, CaseIterable, Identifiable {
    case birthday, firstSchoolDay, newSibling, firstLostTooth
    case storyDay, childrensDay, summerHoliday, backToSchool

    /// Çocuğun kendi günleri: ebeveynin ekleyebildikleri.
    static let personal: [SpecialDayKind] = [.birthday, .firstSchoolDay, .newSibling, .firstLostTooth]

    var id: String { rawValue }

    /// The engine's occasion id (`occasion_library_v1.json`).
    var occasionID: String {
        switch self {
        case .birthday: return "occasion_birthday"
        case .firstSchoolDay: return "occasion_first_school_day"
        case .newSibling: return "occasion_new_sibling"
        case .firstLostTooth: return "occasion_first_lost_tooth"
        case .storyDay: return "occasion_story_day"
        case .childrensDay: return "occasion_childrens_day"
        case .summerHoliday: return "occasion_summer_holiday"
        case .backToSchool: return "occasion_back_to_school"
        }
    }

    init?(occasionID: String) {
        guard let kind = Self.allCases.first(where: { $0.occasionID == occasionID }) else { return nil }
        self = kind
    }

    var title: String {
        switch self {
        case .birthday: return "Doğum günü"
        case .firstSchoolDay: return "Okulun ilk günü"
        case .newSibling: return "Yeni kardeş"
        case .firstLostTooth: return "İlk düşen diş"
        case .storyDay: return "Masal Günü"
        case .childrensDay: return "23 Nisan"
        case .summerHoliday: return "Yaz tatili"
        case .backToSchool: return "Okula dönüş"
        }
    }

    /// The chip in "Masalda kimler olsun?".
    var chipTitle: String {
        switch self {
        case .birthday: return "Doğum günü masalı"
        case .firstSchoolDay: return "Okulun ilk günü masalı"
        case .newSibling: return "Yeni kardeş masalı"
        case .firstLostTooth: return "İlk diş masalı"
        case .storyDay: return "Masal Günü masalı"
        case .childrensDay: return "23 Nisan masalı"
        case .summerHoliday: return "Yaz tatili masalı"
        case .backToSchool: return "Okula dönüş masalı"
        }
    }

    var symbol: String {
        switch self {
        case .birthday: return "gift"
        case .firstSchoolDay: return "backpack"
        case .newSibling: return "figure.and.child.holdinghands"
        case .firstLostTooth: return "mouth"
        case .storyDay: return "book"
        case .childrensDay: return "flag"
        case .summerHoliday: return "sun.max"
        case .backToSchool: return "pencil.and.ruler"
        }
    }

    /// The engine request. A sibling is passed by name only, and only for
    /// "Yeni kardeş"; without one the story says "küçük kardeşi".
    func request(sibling: FamilyCharacter?) -> OccasionRequest {
        let cast = self == .newSibling
            ? sibling.flatMap { $0.relation.kind == .sibling ? FamilyCast(name: $0.name, relation: .sibling) : nil }
            : nil
        return OccasionRequest(kind: ContentID(occasionID), sibling: cast)
    }
}

/// One special day of one child.
struct SpecialDay: Codable, Equatable, Identifiable {
    var kind: SpecialDayKind
    /// `yyyy-MM-dd` (Gregorian, `SeriesClock.day` format); nil when the parent
    /// gave no date.
    var day: String?
    /// For `newSibling`: a sibling from the child's Masal ailem.
    var siblingID: UUID?

    var id: SpecialDayKind { kind }

    init(kind: SpecialDayKind, day: String? = nil, siblingID: UUID? = nil) {
        self.kind = kind
        self.day = day
        self.siblingID = siblingID
    }
}

/// When a special day is offered while writing a story: undated, or dated
/// within 14 days before and 7 days after today, counted in whole days in the
/// device's time zone (`SeriesClock` pattern).
enum SpecialDayWindow {
    static let pastLimit = 14
    static let aheadLimit = 7

    /// A birthday comes back every year (17 Kasım 2026): only its month and
    /// day count, so the child's birth date or last year's party both work.
    /// The other days happen once and keep their year.
    static func isActive(_ day: SpecialDay, today: Date, timeZone: TimeZone = .current) -> Bool {
        guard let stored = day.day else { return true }
        let offsets: [Int]
        if day.kind == .birthday {
            offsets = yearlyOffsets(to: stored, today: today, timeZone: timeZone)
        } else {
            offsets = daysFromToday(to: stored, today: today, timeZone: timeZone).map { [$0] } ?? []
        }
        return offsets.contains { $0 >= -pastLimit && $0 <= aheadLimit }
    }

    /// Whole days from today to last year's, this year's and next year's
    /// occurrence of the stored month and day. 29 February falls on the 28th
    /// in a common year. Empty when the stored day is unreadable.
    static func yearlyOffsets(to stored: String, today: Date, timeZone: TimeZone) -> [Int] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = stored.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, (1...12).contains(parts[1]), (1...31).contains(parts[2]) else { return [] }
        let start = calendar.startOfDay(for: today)
        let year = calendar.component(.year, from: start)
        return (year - 1...year + 1).compactMap { candidate in
            var day = parts[2]
            if parts[1] == 2, day == 29, !isLeap(candidate) { day = 28 }
            guard let date = calendar.date(from: DateComponents(year: candidate, month: parts[1], day: day))
            else { return nil }
            return calendar.dateComponents([.day], from: start, to: date).day
        }
    }

    private static func isLeap(_ year: Int) -> Bool {
        (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
    }

    /// Whole days from today to the stored day; negative when it has passed.
    static func daysFromToday(to stored: String, today: Date, timeZone: TimeZone) -> Int? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = stored.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
              let date = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        else { return nil }
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: today), to: date).day
    }

    /// A picked date as stored.
    static func dayString(_ date: Date, timeZone: TimeZone = .current) -> String {
        SeriesClock.day(of: date, in: timeZone)
    }
}

/// The calendar's own days. Every one falls on the same dates each year, so no
/// yearly table is needed. The summer holiday starts after the latest school
/// report day and ends before going back; both edges are wide on purpose.
///
/// Nothing is counted down and nothing is lost: a story written for a day stays
/// in the library, and no badge or sticker is tied to the date.
enum CalendarDays {
    /// Month and day, both ends included.
    private static let windows: [(kind: SpecialDayKind, from: Int, through: Int)] = [
        (.storyDay, 3_19, 3_22),
        (.childrensDay, 4_19, 4_25),
        (.summerHoliday, 6_27, 8_31),
        (.backToSchool, 9_01, 9_20),
    ]

    /// 18 Mart, 15 Temmuz ve 10 Kasım: no calendar day is offered
    /// (`docs/OZEL_GUN_TEMA_PLANI.md`, "Sessiz günler").
    private static let quiet: Set<Int> = [3_18, 7_15, 11_10]

    static func active(today: Date, timeZone: TimeZone = .current) -> [SpecialDayKind] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.month, .day], from: today)
        let day = (parts.month ?? 0) * 100 + (parts.day ?? 0)
        guard !quiet.contains(day) else { return [] }
        return windows.filter { $0.from <= day && day <= $0.through }.map(\.kind)
    }
}

/// The special days on this device, per child: `UserDefaults`, one key each.
struct SpecialDayStore {
    var defaults: UserDefaults = .standard
    static let keyPrefix = "mp_specialdays_"

    private func key(_ profileID: UUID) -> String { Self.keyPrefix + profileID.uuidString }

    /// In the order of `SpecialDayKind.personal`. An unreadable list reads as
    /// empty: a lost special day only means one chip fewer.
    func days(for profileID: UUID) -> [SpecialDay] {
        guard let data = defaults.data(forKey: key(profileID)),
              let days = try? JSONDecoder().decode([SpecialDay].self, from: data) else { return [] }
        return SpecialDayKind.personal.compactMap { kind in days.first { $0.kind == kind } }
    }

    /// One per kind: saving a kind replaces its earlier record.
    func save(_ day: SpecialDay, for profileID: UUID) {
        var days = days(for: profileID).filter { $0.kind != day.kind }
        days.append(day)
        write(days, for: profileID)
    }

    func delete(_ kind: SpecialDayKind, for profileID: UUID) {
        write(days(for: profileID).filter { $0.kind != kind }, for: profileID)
    }

    /// Profile deletion.
    func deleteAll(for profileID: UUID) {
        defaults.removeObject(forKey: key(profileID))
    }

    /// The days to offer as chips today: the child's own first, then the
    /// calendar's. A child starting school is not also going back to it.
    func activeKinds(for profileID: UUID, today: Date = Date(), timeZone: TimeZone = .current) -> [SpecialDayKind] {
        let own = days(for: profileID)
            .filter { SpecialDayWindow.isActive($0, today: today, timeZone: timeZone) }.map(\.kind)
        let shared = CalendarDays.active(today: today, timeZone: timeZone)
            .filter { !($0 == .backToSchool && own.contains(.firstSchoolDay)) }
        return own + shared
    }

    private func write(_ days: [SpecialDay], for profileID: UUID) {
        guard !days.isEmpty else { return defaults.removeObject(forKey: key(profileID)) }
        guard let data = try? JSONEncoder().encode(days) else { return }
        defaults.set(data, forKey: key(profileID))
    }
}
