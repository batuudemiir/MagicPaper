import SwiftUI

/// "Okuma ve uyku": ebeveynin en sık dokunduğu iki aile kuralı, uyku saati
/// (`MPBedtime`) ve günlük okuma süresi (`MPReadingBudget`).
///
/// 23 Aralık 2026'da "Büyükler için"den kendi sayfasına çıktı: tepede ay
/// sürüklenir, gök kararır; süre bir mumdur. İkisinin de altında aynı işi yapan
/// satır durur (saat seçici, süre çipleri).
struct ParentReadingView: View {
    @EnvironmentObject private var settings: MPSettingsStore
    let onBack: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    private var moon: BedtimeSky { BedtimeSky(hour: settings.bedtimeHour, minute: settings.bedtimeMinute) }
    private var moonSpot: CGPoint {
        let place = BedtimeSky.position(travel: moon.travel)
        return CGPoint(x: place.x, y: place.up)
    }
    private var clock: String { MPReminder.clockLabel(hour: settings.bedtimeHour, minute: settings.bedtimeMinute) }

    var body: some View {
        ParentWorldPage(MPParentHeader(title: "Okuma ve uyku",
                                       subtitle: settings.bedtime ? "Ayı sürükle, uyku saati değişsin" : "Uyku saati kapalı",
                                       onBack: onBack),
                        sky: .evening(settings.bedtime ? moon.darkness : 0, moon: moonSpot), sceneHeight: BedtimeScene.height) { stage in
            BedtimeScene(sky: moon, isOn: settings.bedtime, spoken: clock, stage: stage) { next in
                settings.bedtimeHour = next.clock.hour
                settings.bedtimeMinute = next.clock.minute
            }
        } content: {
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
                }
            }
            ParentSection(title: "Günlük okuma süresi") {
                ParentToggleRow(systemImage: "book", tone: .peach, title: "Süre sınırı",
                                subtitle: settings.screenLimit
                                    ? "\(settings.screenLimitMinutes) dakika, sonra \u{201C}Yarın devam\u{201D}"
                                    : "Sınır yok",
                                isOn: $settings.screenLimit)
                if settings.screenLimit { limit }
            }
        }
        .animation(MP.M.gated(MP.M.base), value: settings.screenLimit)
        .animation(MP.M.gated(MP.M.base), value: settings.bedtime)
    }

    private var limit: some View {
        HStack(alignment: .bottom, spacing: MPSpacing.md) {
            if !typeSize.isAccessibilitySize {
                ReadingCandle(minutes: settings.screenLimitMinutes, isOn: settings.screenLimit)
            }
            MPFlowLayout(spacing: MPSpacing.sm) {
                ForEach(MPReadingBudget.choices, id: \.self) { minutes in
                    MPChip(title: "\(minutes) dk", isSelected: settings.screenLimitMinutes == minutes) {
                        MPHaptics.selection()
                        settings.screenLimitMinutes = minutes
                    }
                    .accessibilityLabel("Günde \(minutes) dakika")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, MPSpacing.md)
        .padding(.bottom, MPSpacing.md)
    }

    private var bedtimeTime: Binding<Date> {
        Binding(
            get: {
                var c = DateComponents()
                c.hour = settings.bedtimeHour
                c.minute = settings.bedtimeMinute
                return Calendar.current.date(from: c) ?? Date()
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                settings.bedtimeHour = c.hour ?? 20
                settings.bedtimeMinute = c.minute ?? 30
            }
        )
    }
}

#Preview("Okuma ve uyku") {
    ParentReadingView(onBack: {})
        .environmentObject(MPAppState())
        .environmentObject(MPSettingsStore.shared)
}
