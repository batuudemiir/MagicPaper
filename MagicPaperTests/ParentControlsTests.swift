import XCTest
@testable import MagicPaper

/// Ebeveyn denetimleri: ekranda yazan şeyin gerçekten olması.
///
/// Bu üç anahtar (hatırlatma, ekran süresi, onay) uygulamada bir yıl boyunca
/// **açık** göründü ve hiçbiri bir şey yapmadı. Testlerin buradaki işi bir
/// regresyonu yakalamak değil: anahtarların arkasında artık bir kural olduğunu
/// söylemek. Kural silinirse ekran yine bir şey vaat ediyor olacak.
final class ParentControlsTests: XCTestCase {

    // MARK: - Günlük okuma bütçesi

    /// Limit kapalıyken ölçülecek bir şey yoktur — "çok büyük bir sayı" değil.
    func testDisabledBudgetHasNoRemainder() {
        let budget = MPReadingBudget(isEnabled: false, dailyLimitMinutes: 30,
                                     secondsBeforeSession: 99_999)
        XCTAssertNil(budget.remainingSeconds(sessionSeconds: 0))
        XCTAssertFalse(budget.isExhausted(sessionSeconds: 99_999))
    }

    func testRemainderCountsTodayPlusThisSession() {
        let budget = MPReadingBudget(isEnabled: true, dailyLimitMinutes: 30,
                                     secondsBeforeSession: 10 * 60)
        XCTAssertEqual(budget.remainingSeconds(sessionSeconds: 0), 20 * 60)
        XCTAssertEqual(budget.remainingSeconds(sessionSeconds: 5 * 60), 15 * 60)
    }

    func testBudgetIsExhaustedWhenTheDayIsSpent() {
        let budget = MPReadingBudget(isEnabled: true, dailyLimitMinutes: 30,
                                     secondsBeforeSession: 29 * 60)
        XCTAssertFalse(budget.isExhausted(sessionSeconds: 30))
        XCTAssertTrue(budget.isExhausted(sessionSeconds: 60))
    }

    /// Bütçesi zaten dolmuş bir gün, okuyucu açılır açılmaz doludur.
    /// (Okuyucu bu durumda masalı hiç açmadan kapanış yaprağını gösterir.)
    func testAlreadySpentBeforeOpening() {
        let budget = MPReadingBudget(isEnabled: true, dailyLimitMinutes: 15,
                                     secondsBeforeSession: 20 * 60)
        XCTAssertTrue(budget.isExhausted(sessionSeconds: 0))
        XCTAssertEqual(budget.remainingSeconds(sessionSeconds: 0), 0,
                       "aşılmış bütçe negatife düşmez")
    }

    /// Ekranda seçilebilen her değerin gerçek bir bütçe olması gerekir.
    /// Sıfır dakikalık bir "limit", masalı açılmadan kapatan bir ayar olurdu.
    func testEveryOfferedLimitIsUsable() {
        for minutes in MPReadingBudget.choices {
            let budget = MPReadingBudget(isEnabled: true, dailyLimitMinutes: minutes,
                                         secondsBeforeSession: 0)
            XCTAssertEqual(budget.remainingSeconds(sessionSeconds: 0), Double(minutes) * 60)
            XCTAssertFalse(budget.isExhausted(sessionSeconds: 0))
        }
    }

    // MARK: - Bugünlük ek süre

    /// "15 dakika daha" yalnızca bugünün ve yalnızca o çocuğundur.
    func testExtraTimeLastsOneDayAndBelongsToOneChild() throws {
        let suite = "ParentControlsTests.extra"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let (child, sibling) = (UUID(), UUID())
        let today = Date(timeIntervalSince1970: 1_798_000_000)
        MPExtraTime.add(for: child, limitMinutes: 30, secondsToday: 30 * 60, defaults: defaults, now: today)
        MPExtraTime.add(for: child, limitMinutes: 30, secondsToday: 30 * 60, defaults: defaults, now: today)
        XCTAssertEqual(MPExtraTime.minutes(for: child, defaults: defaults, now: today), 30)
        XCTAssertEqual(MPExtraTime.minutes(for: sibling, defaults: defaults, now: today), 0)
        XCTAssertEqual(MPExtraTime.minutes(for: child, defaults: defaults, now: today.addingTimeInterval(86_400)), 0)
    }

    /// Sınır gün içinde düşürülmüş olsa da ek süre gerçekten 15 dakika okutur.
    func testExtraTimeCoversWhatIsAlreadyOver() {
        let spent: Double = 50 * 60
        let extra = MPExtraTime.extended(0, limitMinutes: 15, secondsToday: spent)
        let budget = MPReadingBudget(isEnabled: true, dailyLimitMinutes: 15 + extra, secondsBeforeSession: spent)
        XCTAssertEqual(budget.remainingSeconds(sessionSeconds: 0), 15 * 60)
        XCTAssertEqual(MPExtraTime.extended(0, limitMinutes: 60, secondsToday: 60), 15)
    }

    // MARK: - Çocuk başına süre

    @MainActor
    func testEachSiblingKeepsTheirOwnLimit() {
        let settings = MPSettingsStore.shared
        let (limits, minutes) = (settings.childLimits, settings.screenLimitMinutes)
        defer { settings.childLimits = limits; settings.screenLimitMinutes = minutes }
        let (older, younger) = (UUID(), UUID())
        settings.setLimitMinutes(30, for: older, among: 1)
        settings.setLimitMinutes(15, for: younger, among: 2)
        XCTAssertEqual(settings.limitMinutes(for: older), 30)
        XCTAssertEqual(settings.limitMinutes(for: younger), 15)
        settings.setLimitMinutes(45, for: older, among: 1)
        XCTAssertEqual(settings.limitMinutes(for: older), 45)
        XCTAssertTrue(settings.childLimits.isEmpty)
    }

    // MARK: - Ayarlar'ın satırları

    func testSettingsRowsSayTheCurrentValue() {
        XCTAssertEqual(ParentSettingsSummary.evening(bedtime: "20.30", reminder: nil),
                       "Uyku saati 20.30 · Hatırlatma kapalı")
        XCTAssertEqual(ParentSettingsSummary.reading(limits: [], size: nil), "Süre sınırı yok · Yazı: yaşa göre")
        XCTAssertEqual(ParentSettingsSummary.reading(limits: [30, 30], size: "Büyük"), "Günde 30 dakika · Yazı: büyük")
        XCTAssertEqual(ParentSettingsSummary.reading(limits: [45, 15], size: nil), "Günde 15-45 dakika · Yazı: yaşa göre")
        XCTAssertEqual(ParentSettingsSummary.sound(sounds: true, haptics: false), "Sesler açık, titreşim kapalı")
    }

    func testWeekIsReadWithFullDayNames() {
        XCTAssertEqual(ParentInsight.weekSpoken(minutes: [12, 0, 8, 0, 0, 0, 0], average: 10),
                       "Okunan günlerde ortalama 10 dakika. Pazartesi 12 dakika, Çarşamba 8 dakika")
        XCTAssertEqual(ParentInsight.weekSpoken(minutes: [0, 0, 0, 0, 0, 0, 0], average: nil),
                       "Bu hafta henüz okuma kaydı yok.")
    }

    // MARK: - Abonelik

    func testPlanLineSaysOnlyWhatTheStoreSays() throws {
        let day = try XCTUnwrap(Calendar.current.date(from: DateComponents(year: 2027, month: 1, day: 3, hour: 12)))
        func line(_ id: String, _ date: Date?, renews: Bool = true, trial: Bool = false) -> String {
            MPPlanDetail(productID: id, date: date, renews: renews, isTrial: trial).line
        }
        XCTAssertEqual(line("magicpaper_premium_yearly", day), "Yıllık plan. Yenilenme: 3 Ocak 2027")
        XCTAssertEqual(line("magicpaper_premium_monthly", day, renews: false),
                       "Aylık plan. Son gün: 3 Ocak 2027. Yenilenmeyecek.")
        XCTAssertEqual(line("magicpaper_premium_yearly", day, trial: true),
                       "Yıllık plan. Ücretsiz deneme bitişi: 3 Ocak 2027")
        XCTAssertEqual(line("promo", nil), "Abonelik açık")
    }

    // MARK: - Raf süzgeci

    /// Masal onayı kalktı (14 Kasım 2026): okunabilen her masal rafta.
    func testEveryReadableStoryIsVisible() {
        let stories = [story(.completed), story(.completed), story(.writingStory)]
        XCTAssertEqual(MPStoryGate.visible(stories).count, 3)
    }

    private func story(_ status: StoryStatus) -> Story {
        var s = ReaderFixtures.textStory(pages: 2)
        s.status = status
        return s
    }
}
