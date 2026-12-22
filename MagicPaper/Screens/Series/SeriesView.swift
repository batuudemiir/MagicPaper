import SwiftUI

/// 18 · Seri masal (`SeriMasal`).
///
/// Beş bölüm: okunanlar tikli, açılan bölüm "Bu akşam hazır", bir sonraki
/// "Yarın". Bölüm kilidi FAZ 13 kuralı: bir bölüm, öncekinin okunduğu günün
/// ertesi günü açılır. Geri sayım yok.
struct SeriesView: View {
    let childID: UUID

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var series = SeriesManager.shared
    @ObservedObject private var library = StoryGenerationManager.shared

    /// Yeni açılan bölümün kilidi: çocuk açıldığını ilk gördüğünde bir kez.
    @State private var unlocks = 0
    @State private var unlockWaits = false
    /// Son görülen okunmuş bölüm sayısı; çizgi oradan uzar.
    @State private var readBefore: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Row: Identifiable {
        enum State { case read, ready(UUID), tomorrow, later }
        let id: Int
        let title: String
        let detail: String
        let state: State
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            if let current = series.openSeries(for: childID) {
                VStack(alignment: .leading, spacing: MPSpacing.lg) {
                    header(current)
                    progressCard(rows(current))
                    VStack(spacing: MPSpacing.md) {
                        ForEach(rows(current)) { row in episodeRow(row) }
                    }
                    Text("Her akşam yeni bir bölüm açılır. Bölümler bir öncekinin kaldığı yerden devam eder.")
                        .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, MPSpacing.screenH)
                .padding(.bottom, MPSpacing.xxxl)
            } else {
                VStack {
                    backButton
                    MPStateView(mascot: .reading, tone: .peach, title: SeriesCopy.completedTitle,
                                message: SeriesCopy.completedBody) {
                        MPButton(title: "Kitaplığa dön") { close() }
                    }
                }
                .padding(.horizontal, MPSpacing.screenH)
            }
        }
        .background(alignment: .top) {
            HeaderWash(height: 300, color: MPWorldTone.peach.soft)
        }
        .background(MPColor.backgroundSurface.ignoresSafeArea())
        .onAppear {
            series.refreshUnlocks(for: childID)
            playUnlock()
        }
    }

    private static func readCount(_ rows: [Row]) -> Int {
        rows.filter { if case .read = $0.state { return true }; return false }.count
    }

    private func playUnlock() {
        guard let current = series.openSeries(for: childID) else { return }
        let all = rows(current)
        let ready = all.first { if case .ready = $0.state { return true }; return false }?.id
        let read = Self.readCount(all)
        let key = "mp_seriesSeen_" + current.firstStoryID.uuidString
        let token = "\(read)-\(ready ?? 0)"
        let seen = UserDefaults.standard.string(forKey: key)
        guard seen != token else { return }
        UserDefaults.standard.set(token, forKey: key)
        // İlk ziyarette önceki hâl bilinmez; hiçbir şey açılmış gibi yapılmaz.
        guard let seen, ready != nil, !reduceMotion else { return }
        readBefore = seen.split(separator: "-").first.flatMap { Int($0) }
        unlockWaits = true
        Task { @MainActor in
            unlocks += 1
            try? await Task.sleep(for: .seconds(MP.M.LockBeat.open))
            MPHaptics.tap()
        }
    }

    /// Kilit anının saati; oynamadığında son kare.
    private func lockClock<V: View>(@ViewBuilder _ content: @escaping (LockFrame) -> V) -> some View {
        MPClock(run: unlocks, seconds: MP.M.LockBeat.total, waits: unlockWaits) { t in
            content(LockMotion.frame(at: t))
        }
    }

    private func close() {
        app.router.closeKidPage()
    }

    private var backButton: some View {
        HStack {
            MPCircleButton(systemImage: "chevron.left", accessibilityLabel: "Geri", action: close)
            Spacer()
        }
        .padding(.top, MPSpacing.sm)
    }

    private func header(_ s: StorySeries) -> some View {
        VStack(alignment: .leading, spacing: MPSpacing.lg) {
            backButton
            HStack(spacing: MPSpacing.lg) {
                MPIcon("pawprint", size: 44, weight: .semibold)
                    .foregroundStyle(MPWorldTone.peach.deep)
                    .frame(width: 104, height: 104)
                    .background(MPColor.backgroundSurface, in: RoundedRectangle(cornerRadius: MPRadius.hero))
                    .rotationEffect(.degrees(-4))
                    .mpShadow(.raised)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                    Text("Seri masal").mpText(.eyebrow).foregroundStyle(MPColor.textSecondary)
                    Text(s.firstStoryTitle).mpText(.page).foregroundStyle(MPColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text("\(s.childName) için").mpText(.supporting).foregroundStyle(MPColor.textSecondary)
                }
            }
        }
    }

    private func rows(_ s: StorySeries) -> [Row] {
        var out = [Row(id: 1, title: s.firstStoryTitle,
                       detail: "\(library.getStory(id: s.firstStoryID)?.pages.count ?? 0) sayfa", state: .read)]
        var previousRead = true
        for episode in s.episodes {
            let state: Row.State
            if episode.read != nil { state = .read }
            else if let id = episode.storyID { state = .ready(id) }
            else { state = previousRead ? .tomorrow : .later }
            previousRead = episode.read != nil
            out.append(Row(id: episode.number, title: episode.title,
                           detail: "\(episode.pages.count) sayfa", state: state))
        }
        return out
    }

    private func progressCard(_ rows: [Row]) -> some View {
        let read = Self.readCount(rows)
        let before = Double(min(readBefore ?? read, read))
        return HStack(spacing: MPSpacing.md) {
            Text("\(read) / \(rows.count) bölüm").mpText(.cardTitle).fontWeight(.black)
                .foregroundStyle(MPColor.textPrimary)
            GeometryReader { geo in
                Capsule().fill(MPColor.backgroundSunken)
                    .overlay(alignment: .leading) {
                        lockClock { f in
                            let shown: Double = before + (Double(read) - before) * f.line
                            let share = CGFloat(shown / Double(max(rows.count, 1)))
                            Capsule().fill(MPWorldTone.peach.deep).frame(width: geo.size.width * share)
                        }
                    }
            }
            .frame(height: 10)
        }
        .padding(.horizontal, MPSpacing.lg)
        .padding(.vertical, MPSpacing.md)
        .background(MPColor.backgroundSurface.opacity(0.85), in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(rows.count) bölümden \(read) bölüm okundu")
    }

    @ViewBuilder
    private func episodeRow(_ row: Row) -> some View {
        let isReady: Bool = { if case .ready = row.state { return true }; return false }()
        let isLocked: Bool = { switch row.state { case .tomorrow, .later: return true; default: return false } }()
        HStack(spacing: MPSpacing.md) {
            Text("\(row.id)").mpText(.cardTitle).foregroundStyle(MPWorldTone.peach.deep)
                .frame(width: 40, height: 40)
                .background(MPWorldTone.peach.soft, in: RoundedRectangle(cornerRadius: MPRadius.sm))
            VStack(alignment: .leading, spacing: 2) {
                Text(row.title).mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(isReady ? "Bu akşam hazır" : row.detail).mpText(.footnote).foregroundStyle(MPColor.textSecondary)
            }
            Spacer(minLength: MPSpacing.sm)
            switch row.state {
            case .read:
                // Yalnızca son gelişten beri okunan bölümün tiki yeniden basılır.
                let isNew = row.id > (readBefore ?? row.id)
                lockClock { f in
                    MPIcon("checkmark.circle", size: 26, weight: .semibold).foregroundStyle(MPColor.statusSuccess)
                        .mpHeld(isNew ? f.check : .rest)
                        .opacity(isNew && !f.checkShown ? 0 : 1)
                }
                .accessibilityLabel("Okundu")
            case .ready(let id):
                lockClock { f in
                    MPButton(title: SeriesCopy.readyAction, systemImage: "play.fill", size: .small) {
                        if let story = library.getStory(id: id) { app.read(story) }
                    }
                    .scaleEffect(max(0.001, f.button))
                    .overlay {
                        // Kilit sallanır, açılır ve düşer; yerine düğme gelir.
                        MPIcon("lock", size: 22, weight: .semibold).foregroundStyle(MPColor.textSecondary)
                            .rotationEffect(.radians(f.shake), anchor: .top)
                            .offset(y: f.fall * MP.S.x10)
                            .opacity(1 - f.fall)
                            .accessibilityHidden(true)
                    }
                }
                // Düğme kendi genişliğini korur; sıkışan başlık satırı kırılır.
                .fixedSize()
                .layoutPriority(1)
            case .tomorrow:
                Label("Yarın", systemImage: "lock").mpText(.supporting).foregroundStyle(MPColor.textSecondary)
                    .fixedSize()
                    .layoutPriority(1)
            case .later:
                MPIcon("lock", size: 18, weight: .semibold).foregroundStyle(MPColor.textTertiary)
                    .accessibilityLabel("Daha sonra")
            }
        }
        .padding(MPSpacing.lg)
        .background(isReady ? MPWorldTone.sky.soft : (isLocked ? MPColor.backgroundSunken : MPColor.backgroundSurface),
                    in: RoundedRectangle(cornerRadius: MPRadius.card))
        .opacity(isLocked ? 0.8 : 1)
        .accessibilityElement(children: .combine)
    }
}
