import SwiftUI

/// "Akşam": uyku vaktine ait her ayar (24 Aralık 2026). Uyku saati, hatırlatma,
/// akşam sırası ve Gece kâğıdı önceden dört ayrı yerdeydi.
///
/// Tepede ay sürüklenir, gök kararır (23 Aralık); altında aynı işi yapan saat satırı.
struct ParentEveningView: View {
    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var settings: MPSettingsStore
    @ObservedObject private var profileManager = ProfileManager.shared
    @Environment(\.scenePhase) private var scenePhase
    let onBack: () -> Void

    /// iOS bildirimi reddettiyse anahtar açık kalamaz; ekran bunu söylemek
    /// zorunda, yoksa ebeveyn açık bir anahtara bakıp hiç bildirim almaz.
    @State private var notificationsDenied = false

    private var moon: BedtimeSky { BedtimeSky(hour: settings.bedtimeHour, minute: settings.bedtimeMinute) }
    private var moonSpot: CGPoint {
        let place = BedtimeSky.position(travel: moon.travel)
        return CGPoint(x: place.x, y: place.up)
    }
    private var clock: String { MPReminder.clockLabel(hour: settings.bedtimeHour, minute: settings.bedtimeMinute) }

    var body: some View {
        ParentWorldPage(MPParentHeader(title: "Akşam",
                                       subtitle: settings.bedtime ? "Ayı sürükle, uyku saati değişsin" : "Uyku saati kapalı",
                                       onBack: onBack),
                        sky: .evening(settings.bedtime ? moon.darkness : 0, moon: moonSpot), sceneHeight: BedtimeScene.height) { stage in
            BedtimeScene(sky: moon, isOn: settings.bedtime, spoken: clock, stage: stage) { next in
                settings.bedtimeHour = next.clock.hour
                settings.bedtimeMinute = next.clock.minute
            }
        } content: {
            bedtimeSection
            reminderSection
        }
        .animation(MP.M.gated(MP.M.base), value: settings.bedtime)
        .animation(MP.M.gated(MP.M.base), value: settings.reminder)
        // İzin Sistem Ayarları'ndan geri alınmış ya da verilmiş olabilir.
        .task(id: scenePhase) {
            guard scenePhase == .active, settings.reminder || notificationsDenied else { return }
            notificationsDenied = await !MPReminder.isAuthorised()
        }
    }

    // MARK: - Uyku saati

    private var bedtimeSection: some View {
        ParentSection(title: "Uyku saati") {
            ParentToggleRow(systemImage: "moon", tone: .lav, title: "Uyku saati",
                            subtitle: settings.bedtime ? "\(clock) ve sonrasında uyku masalı öne çıkar" : "Kapalı",
                            isOn: $settings.bedtime)
            if settings.bedtime {
                MPRowDivider(area: .parent)
                MPListRow(systemImage: "clock", tone: .lav, title: "Uyku saati başlangıcı") {
                    DatePicker("Uyku saati başlangıcı", selection: bedtimeTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .tint(MPColor.actionPrimary)
                }
                MPRowDivider(area: .parent)
                ParentToggleRow(systemImage: "book", tone: .sky, title: "Gece kâğıdı",
                                subtitle: "Uyku saatinden sonra masal koyu kâğıtta açılır",
                                isOn: $settings.autoNight)
            }
            MPRowDivider(area: .parent)
            ParentToggleRow(systemImage: "checklist", tone: .mint, title: "Akşam sırası",
                            subtitle: "Uyku masalında diş, pijama, masal, ışık sırası görünür",
                            isOn: $settings.bedtimeRoutine)
        }
    }

    private var bedtimeTime: Binding<Date> {
        clockBinding(hour: settings.bedtimeHour, minute: settings.bedtimeMinute) { hour, minute in
            settings.bedtimeHour = hour
            settings.bedtimeMinute = minute
        }
    }

    // MARK: - Hatırlatma

    private var reminderSection: some View {
        ParentSection(title: "Hatırlatma") {
            ParentToggleRow(systemImage: "bell", tone: .yellow, title: "Masal saati hatırlatması",
                            subtitle: reminderDescription,
                            isOn: Binding(get: { settings.reminder && !notificationsDenied }, set: setReminder))
            if notificationsDenied {
                MPRowDivider(area: .parent)
                ParentRowButton(systemImage: "exclamationmark.triangle", tone: .pink,
                                title: "Bildirimlere izin verilmedi",
                                subtitle: "Sistem Ayarları'ndan açabilirsin", action: openSystemSettings)
            } else if settings.reminder {
                MPRowDivider(area: .parent)
                MPListRow(systemImage: "clock", tone: .yellow, title: "Hatırlatma saati") {
                    DatePicker("Hatırlatma saati", selection: reminderTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .tint(MPColor.actionPrimary)
                }
            }
        }
    }

    private var reminderDescription: String {
        guard settings.reminder, !notificationsDenied else { return "Kapalı" }
        return "Akşamları \(MPReminder.clockLabel(hour: settings.reminderHour, minute: settings.reminderMinute)), masal okunan akşam gelmez"
    }

    private var childName: String? { profileManager.currentProfile?.name }

    private var reminderTime: Binding<Date> {
        clockBinding(hour: settings.reminderHour, minute: settings.reminderMinute) { hour, minute in
            settings.reminderHour = hour
            settings.reminderMinute = minute
            guard settings.reminder else { return }
            let who = childName
            Task { @MainActor in _ = await MPReminder.enable(hour: hour, minute: minute, childName: who) }
        }
    }

    /// İzin tam burada isteniyor: ebeveyn ne için olduğunu okuyup anahtara
    /// dokunduğu anda.
    private func setReminder(_ on: Bool) {
        guard on else {
            settings.reminder = false
            MPReminder.disable()
            return
        }
        Task { @MainActor in
            let result = await MPReminder.enable(hour: settings.reminderHour, minute: settings.reminderMinute,
                                                 childName: childName)
            switch result {
            case .scheduled:
                settings.reminder = true
                notificationsDenied = false
                app.showToast("Her akşam \(MPReminder.clockLabel(hour: settings.reminderHour, minute: settings.reminderMinute)) hatırlatılacak",
                              symbol: "bell")
            case .denied:
                settings.reminder = false
                notificationsDenied = true
            }
        }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    /// DatePicker tarihle çalışır; sakladığımız şey iki sayı.
    private func clockBinding(hour: Int, minute: Int, set: @escaping (Int, Int) -> Void) -> Binding<Date> {
        Binding(
            get: { Calendar.current.date(from: DateComponents(hour: hour, minute: minute)) ?? Date() },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                set(parts.hour ?? 20, parts.minute ?? 30)
            }
        )
    }
}

#Preview("Akşam") {
    ParentEveningView(onBack: {})
        .environmentObject(MPAppState())
        .environmentObject(MPSettingsStore.shared)
}
