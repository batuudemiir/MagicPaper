import Foundation
import UserNotifications

/// Ücretsiz deneme bitmeden hatırlatma (3 Aralık 2026, Batuhan).
///
/// Paywall'un deneme takvimi "Deneme bitmeden sana hatırlatırız" diyordu ama
/// hiçbir yer bu bildirimi planlamıyordu. Tutulmayan söz, "unutursam para
/// kesilir" korkusunu almak yerine büyütür. Artık deneme gerçekten
/// başladığında (RevenueCat `periodType == .trial`) bitişten iki gün önce,
/// akşam bir bildirim planlanır.
///
/// İzin yalnızca satın almanın hemen ardından istenir: ebeveyn o an paywall'da
/// hatırlatma sözünü okumuş durumda. Sonraki güncellemeler izin istemez,
/// yalnızca var olan izinle planı tazeler. Deneme iptal edilir ya da biterse
/// bildirim silinir.
@MainActor
enum MPTrialReminder {

    static let identifier = "mp_trial_reminder"

    /// Deneme bitişi; `nil` ise deneme yok ya da yenilenmeyecek.
    static func sync(trialEnd: Date?, requestPermission: Bool, now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        guard let trialEnd, let fire = MPTrialReminderPlan.fireDate(trialEnd: trialEnd, now: now) else {
            center.removePendingNotificationRequests(withIdentifiers: [identifier])
            return
        }
        guard await authorised(request: requestPermission) else { return }

        let content = UNMutableNotificationContent()
        content.title = "Deneme süren bitiyor"
        content.body = body(trialEnd: trialEnd)
        content.sound = MPSound.Notice.trial.sound
        let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
        // Aynı kimlik eskisinin yerine geçer: plan her güncellemede tek kalır.
        try? await center.add(UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
        ))
    }

    /// Bildirimi okuyan ebeveyn; ne olacağını ve nasıl vazgeçeceğini söyler.
    static func body(trialEnd: Date, locale: Locale = Locale(identifier: "tr_TR")) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.setLocalizedDateFormatFromTemplate("d MMMM")
        return "MagicPaper Premium denemen \(formatter.string(from: trialEnd)) günü bitiyor. "
            + "Devam etmek istemezsen App Store'daki Abonelikler'den iptal edebilirsin."
    }

    private static func authorised(request: Bool) async -> Bool {
        let center = UNUserNotificationCenter.current()
        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined where request:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        default:
            return false
        }
    }
}

/// Hatırlatmanın zamanı; saf hesap, test edilir.
enum MPTrialReminderPlan {
    /// Akşam saati: ebeveynin telefona baktığı, masal saatinden önceki an.
    static let hour = 19

    /// Bitişten iki gün önce saat 19.00; o geçtiyse bir gün önce. İkisi de
    /// geçtiyse (çok kısa deneme ya da geç kurulum) hatırlatma yok.
    static func fireDate(trialEnd: Date, now: Date, calendar: Calendar = .current) -> Date? {
        for daysBefore in [2, 1] {
            guard let day = calendar.date(byAdding: .day, value: -daysBefore, to: trialEnd),
                  let fire = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) else { continue }
            if fire > now && fire < trialEnd { return fire }
        }
        return nil
    }
}
