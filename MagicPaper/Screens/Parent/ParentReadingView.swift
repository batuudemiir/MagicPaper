import SwiftUI

/// "Okuma": günlük süre (`MPReadingBudget`), yazı boyutu ve konuşalım soruları
/// (24 Aralık 2026). Uyku saati "Akşam"a geçti.
///
/// Süre çocuğundur: birden çok çocuk varsa her birinin kendi süresi ve bugünlük
/// "15 dakika daha" satırı olur. Kâğıt okurken seçilir (`ReaderAaPanel`); satır
/// aralığı ve kâğıt dokusu 25 Aralık 2026'da okuyucudan buraya geçti.
struct ParentReadingView: View {
    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var settings: MPSettingsStore
    @ObservedObject private var profileManager = ProfileManager.shared
    let onBack: () -> Void

    /// Bugüne eklenen dakikalar; kaydı `MPExtraTime` tutar.
    @State private var extra: [UUID: Int] = [:]
    @Environment(\.dynamicTypeSize) private var typeSize

    private var children: [UserProfile] { profileManager.profiles }

    var body: some View {
        ParentWorldPage("Okuma", prop: .books, sky: .fox, onBack: onBack) {
            limitSection
            textSection
            ParentSection(title: "Birlikte okuma") {
                ParentToggleRow(systemImage: "bubble.left.and.bubble.right", tone: .mint, title: "Konuşalım soruları",
                                subtitle: "Birkaç sayfada size bir soru önerilir. Cevabı yok, kaydedilmez.",
                                isOn: $settings.talkPrompts)
                ParentToggleRow(systemImage: "puzzlepiece", tone: .lav, title: "Masal oyunları",
                                subtitle: "Masal bitince kısa bir oyun gelir. Uyku vaktinde sessizdir.",
                                isOn: $settings.storyGames)
            }
        }
        .animation(MP.M.gated(MP.M.base), value: settings.screenLimit)
        .onAppear {
            extra = Dictionary(children.map { ($0.id, MPExtraTime.minutes(for: $0.id)) }, uniquingKeysWith: { $1 })
        }
    }

    // MARK: - Günlük süre

    private var limitSection: some View {
        ParentSection(title: "Günlük okuma süresi") {
            ParentToggleRow(systemImage: "clock", tone: .peach, title: "Süre sınırı",
                            subtitle: settings.screenLimit
                                ? "Süre dolunca masal kaldığı yerde yarını bekler"
                                : "Sınır yok",
                            isOn: $settings.screenLimit)
            if settings.screenLimit {
                ForEach(children) { child in
                    MPRowDivider(area: .parent)
                    limit(for: child)
                }
            }
        }
    }

    private func limit(for child: UserProfile) -> some View {
        let chosen = settings.limitMinutes(for: child.id)
        return VStack(alignment: .leading, spacing: MPSpacing.sm) {
            if children.count > 1 {
                Text(verbatim: child.name).mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            HStack(alignment: .bottom, spacing: MPSpacing.md) {
                if children.count == 1, !typeSize.isAccessibilitySize {
                    ReadingCandle(minutes: chosen, isOn: true)
                }
                MPFlowLayout(spacing: MPSpacing.sm) {
                    ForEach(MPReadingBudget.choices, id: \.self) { minutes in
                        MPChip(title: "\(minutes) dk", isSelected: chosen == minutes) {
                            MPHaptics.selection()
                            settings.setLimitMinutes(minutes, for: child.id, among: children.count)
                        }
                        .frame(minHeight: MPSize.minTouchParent)
                        .accessibilityLabel("\(child.name), günde \(minutes) dakika")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button { giveMore(to: child) } label: {
                Label("Bugün \(MPExtraTime.step) dakika daha", systemImage: "plus")
                    .mpText(.supporting).fontWeight(.heavy)
                    .foregroundStyle(MPColor.actionPrimary)
                    .frame(maxWidth: .infinity, minHeight: MPSize.minTouchParent, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(MPPressStyle())
            .accessibilityLabel("\(child.name) için bugün \(MPExtraTime.step) dakika daha")
            if let added = extra[child.id], added > 0 {
                Text("Bugün toplam \(chosen + added) dakika. Yarın yine \(chosen).")
                    .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, MPSpacing.md)
        .padding(.vertical, MPSpacing.sm)
    }

    private func giveMore(to child: UserProfile) {
        let limit = settings.limitMinutes(for: child.id)
        MPExtraTime.add(for: child.id, limitMinutes: limit,
                        secondsToday: MPStreak(profileID: child.id).secondsToday + MPPlayTime.seconds(for: child.id))
        extra[child.id] = MPExtraTime.minutes(for: child.id)
        MPHaptics.selection()
        app.showToast("\(child.name) bugün \(MPExtraTime.step) dakika daha okuyabilir", symbol: "clock")
    }

    // MARK: - Yazı

    /// `nil`: boyut çocuğun yaşından gelir (`MPSettingsStore.effectiveReadSize`).
    private var size: MP.ReadSize? { settings.readSizeChosen ? settings.readSize : nil }

    private var textSection: some View {
        ParentSection(title: "Masal yazısı") {
            MPListRow(systemImage: "textformat.size", tone: .lav, title: "Yazı boyutu",
                      subtitle: "Yaşa göre seçilir, istersen kendin seç") { EmptyView() }
                .accessibilityElement(children: .combine)
            VStack(alignment: .leading, spacing: MPSpacing.sm) {
                sample
                MPFlowLayout(spacing: MPSpacing.sm) {
                    sizeChip(nil, title: "Yaşa göre")
                    ForEach(MP.ReadSize.allCases) { sizeChip($0, title: $0.rawValue) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, MPSpacing.md)
            .padding(.bottom, MPSpacing.md)
            MPRowDivider(area: .parent)
            ParentToggleRow(systemImage: "book", tone: .sky, title: "Kolay okuma",
                            subtitle: "Harflerin arası açılır", isOn: $settings.easyReading)
            MPRowDivider(area: .parent)
            MPListRow(systemImage: "text.alignleft", tone: .mint, title: "Satır aralığı") { EmptyView() }
                .accessibilityElement(children: .combine)
            MPSegmented(options: MP.ReadSpacing.allCases.map { ($0, $0.label) },
                        selection: Binding(get: { settings.readSpacing }, set: { settings.readSpacing = $0 }))
                .padding(.horizontal, MPSpacing.md)
                .padding(.bottom, MPSpacing.md)
            MPRowDivider(area: .parent)
            ParentToggleRow(systemImage: "circle.grid.3x3", tone: .peach, title: "Kâğıt dokusu",
                            isOn: $settings.paperGrain)
        }
    }

    private var sample: some View {
        let points = settings.effectiveReadSize(forAge: profileManager.currentProfile?.age).points
        return Text("Birlikte okuyalım.")
            .font(MP.F.read(points))
            .tracking(ReaderText.tracking(points, easyReading: settings.easyReading))
            .foregroundStyle(MPColor.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityHidden(true)
    }

    private func sizeChip(_ choice: MP.ReadSize?, title: String) -> some View {
        MPChip(title: title, isSelected: size == choice) {
            MPHaptics.selection()
            settings.readSizeChosen = choice != nil
            if let choice { settings.readSize = choice }
        }
        .frame(minHeight: MPSize.minTouchParent)
        .accessibilityLabel("Yazı boyutu, \(title)")
    }
}

#Preview("Okuma") {
    ParentReadingView(onBack: {})
        .environmentObject(MPAppState())
        .environmentObject(MPSettingsStore.shared)
}
