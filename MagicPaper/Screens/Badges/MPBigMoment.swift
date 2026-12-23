import SwiftUI

/// Nadir büyük anlar (hareket seti, 3. aşama; Batuhan, 23 Aralık 2026):
/// ellinci masal, seri bitince beş kitabın tek cilt olması ve yeni yıldız katı.
///
/// Rozet anıyla aynı yerde durur: gündüz, masal sonundan önce, okuyucunun
/// içinde. Oynarken dokunmak sona atlar, sonra "Devam". Ses ve tek titreşim
/// vuruşta. Hareketi Azalt'ta son kare yalnızca belirir. Gece hiç açılmaz.
struct MPMomentStage<Art: View, Footer: View>: View {
    let title: String
    let detail: String?
    let tone: MPWorldTone
    let theme: MP.ReadTheme
    var cue: MPSound.Cue = .ending
    /// Yaprak önceden çizilebilir; an yaprak gerçekten açılınca başlar.
    let isCurrent: Bool
    let onContinue: () -> Void
    @ViewBuilder let art: (Double, BigFrame) -> Art
    @ViewBuilder let footer: () -> Footer

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start: Date?
    @State private var finished = false
    @State private var struck = false

    private typealias Beat = MP.M.BigBeat

    var body: some View {
        TimelineView(.animation(minimumInterval: MP.M.RagiBeat.fluid, paused: finished || start == nil)) { context in
            scene(at: time(context.date))
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: advance)
        .accessibilityElement(children: .contain)
        .accessibilityLabel([title, detail].compactMap { $0 }.joined(separator: " "))
        .task(id: isCurrent) { await play() }
    }

    private func time(_ date: Date) -> Double {
        if finished { return Beat.total }
        guard let start else { return 0 }
        return max(0, date.timeIntervalSince(start))
    }

    private func play() async {
        guard isCurrent, !finished else { return }
        if reduceMotion {
            strike()
            withAnimation(MP.M.slow) { finished = true }
            return
        }
        start = Date()
        try? await Task.sleep(for: .seconds(Beat.hit))
        if !Task.isCancelled { strike() }
        try? await Task.sleep(for: .seconds(Beat.total - Beat.hit))
        finished = true
    }

    private func strike() {
        guard !struck else { return }
        struck = true
        MPHaptics.storyEnding()
        MPSound.play(cue)
    }

    private func advance() {
        guard finished else {
            strike()
            finished = true
            return
        }
        onContinue()
    }

    private func scene(at t: Double) -> some View {
        let f = BigMotion.frame(at: t)
        return ZStack {
            ReaderPaper(theme: theme)
            tone.soft.ignoresSafeArea()
            VStack(spacing: MPSpacing.lg) {
                Spacer(minLength: MP.S.navBarHeight)

                ZStack {
                    Circle().strokeBorder(tone.deep.opacity(0.5 * (1 - f.shock)), lineWidth: MP.S.x2 * (1 - f.shock))
                        .frame(width: MPSize.minTouchHero * 2, height: MPSize.minTouchHero * 2)
                        .scaleEffect(1 + f.shock * 1.2)
                        .opacity(f.shock > 0 ? 1 : 0)
                    art(t, f)
                }
                .frame(maxWidth: .infinity)
                .frame(height: MPSize.minTouchHero * 4)
                .accessibilityHidden(true)

                MascotTouch(mascot: .cheer, width: MPSize.minTouchHero * 1.7,
                            act: f.ragi > 0 && !reduceMotion ? .leap : .still)
                    .offset(y: (1 - f.ragi) * MP.S.x10)
                    .opacity(f.ragi > 0 ? 1 : 0)
                    .accessibilityHidden(true)

                VStack(spacing: MPSpacing.xs) {
                    MPPopText(text: Text(title), time: f.titleTime)
                        .mpText(.page).foregroundStyle(MPColor.textPrimary)
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    if let detail {
                        Text(detail).mpText(.body).foregroundStyle(MPColor.textPrimary)
                            .multilineTextAlignment(.center)
                            .opacity(f.detail)
                    }
                }

                footer().opacity(f.detail)

                Spacer(minLength: MPSpacing.md)

                MPButton(title: "Devam", size: .hero, fullWidth: true, action: onContinue)
                    .padding(.horizontal, MPSpacing.lg)
                    .offset(y: (1 - f.button) * MP.S.x5)
                    .opacity(f.button)
                    .accessibilityHint("Masalın sonuna geçer")
            }
            .scaleEffect(f.punch)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, StoryPageView.gutter)
            .padding(.bottom, MPSpacing.xl)
        }
    }
}

// MARK: - Hangi büyük an

/// Bu masalın bitişiyle gelen nadir an. Aynı ekranda en çok bir tanesi:
/// seri, sonra ellinci masal; rozet ve kat ondan sonra kazanılanlar sırasında durur.
enum MPMilestone: Equatable {
    /// Serinin adı ve bölümlerin kapakları, birinciden sona.
    case series(title: String, covers: [MPBookCover.Art])
    case fiftieth(covers: [MPBookCover.Art])

    static let fiftiethCount = 50
    private static func fiftiethKey(_ child: UUID) -> String { "mp_fiftiethSeen_" + child.uuidString }

    /// `story` okuyucu açıldığındaki hâlidir: o an bitmişse bu bir tekrar okumadır.
    @MainActor
    static func reached(by story: Story, stories: [Story],
                        defaults: UserDefaults = .standard) -> MPMilestone? {
        guard !story.isFinished, let child = story.childProfileID else { return nil }
        let series = SeriesManager.shared
        if series.endingState(for: story, atEnd: true) == .completed, let done = series.series(containing: story) {
            let ids = [done.firstStoryID] + done.episodes.compactMap(\.storyID)
            let covers = ids.compactMap { id in stories.first { $0.id == id } }.map(LibraryShelfModel.coverArt)
            return .series(title: done.firstStoryTitle, covers: covers)
        }
        // Yalnızca kitaplıktaki masal sayılır: açık klasik ya da silinmiş kitap ellinciyi tetiklemez.
        guard stories.contains(where: { $0.id == story.id }) else { return nil }
        let others = stories.filter { $0.id != story.id && $0.childProfileID == child && $0.isFinished }
        guard others.count + 1 == fiftiethCount, !defaults.bool(forKey: fiftiethKey(child)) else { return nil }
        defaults.set(true, forKey: fiftiethKey(child))
        return .fiftieth(covers: (others.suffix(4) + [story]).map(LibraryShelfModel.coverArt))
    }
}

struct MPMilestoneMoment: View {
    let milestone: MPMilestone
    let childName: String
    let theme: MP.ReadTheme
    let isCurrent: Bool
    let onContinue: () -> Void

    @Environment(\.locale) private var locale

    private static let ring: Double = 96
    private static let small: CGFloat = 60

    var body: some View {
        switch milestone {
        case let .series(title, covers):
            MPMomentStage(title: MPAppLanguage.interfaceText("Beş bölüm tek kitap oldu!", locale: locale),
                          detail: MPAppLanguage.interfaceFormat("%@ artık tek ciltte.", locale: locale, title),
                          tone: .peach, theme: theme, isCurrent: isCurrent, onContinue: onContinue) { t, f in
                bound(covers, title: title, at: t, f)
            } footer: { EmptyView() }
        case let .fiftieth(covers):
            MPMomentStage(title: MPAppLanguage.interfaceText("Ellinci masal!", locale: locale),
                          detail: MPAppLanguage.interfaceFormat("%@ tam elli masal okudu.", locale: locale, childName),
                          tone: .yellow, theme: theme, isCurrent: isCurrent, onContinue: onContinue) { t, f in
                fifty(covers, at: t, f)
            } footer: { EmptyView() }
        }
    }

    /// Kapaklar halkada döner, ortada birleşir; vuruşta kalın tek cilt çıkar.
    private func bound(_ covers: [MPBookCover.Art], title: String, at t: Double, _ f: BigFrame) -> some View {
        ZStack {
            ForEach(Array(covers.enumerated()), id: \.offset) { i, art in
                let p = BigMotion.gather(i, of: covers.count, at: t)
                MPBookCover(art: art, width: Self.small)
                    .rotationEffect(.radians(p.angle))
                    .scaleEffect(p.scale)
                    .offset(x: p.x * Self.ring * 1.15, y: p.y * Self.ring)
            }
            if let front = covers.first {
                ZStack(alignment: .leading) {
                    // Cildin kalınlığı: arkadan görünen sayfa blokları.
                    ForEach(0..<4, id: \.self) { i in
                        RoundedRectangle(cornerRadius: MPRadius.md, style: .continuous)
                            .fill(i.isMultiple(of: 2) ? MPColor.backgroundSurface : MPWorldTone.peach.edge)
                            .frame(width: Self.small * 2.2, height: Self.small * 2.2 * MPBookCover.aspect)
                            .offset(x: Double(4 - i) * MP.S.x1, y: Double(4 - i) * MP.S.x1)
                    }
                    MPBookCover(art: front, width: Self.small * 2.2, edge: MPWorldTone.peach.edge)
                    // Sırt: beş bölümün beş bandı.
                    VStack(spacing: MP.S.x3) {
                        ForEach(0..<max(covers.count, 1), id: \.self) { _ in
                            Capsule().fill(MPWorldTone.yellow.soft).frame(width: MP.S.x2, height: MP.S.x1)
                        }
                    }
                    .padding(MP.S.x1)
                    .background(MPWorldTone.peach.deep, in: RoundedRectangle(cornerRadius: MPRadius.xs, style: .continuous))
                }
                .scaleEffect(f.hero)
                .opacity(f.hero > 0 ? 1 : 0)
            }
        }
    }

    /// Sayaç 49'dan 50'ye yuvarlanır, kitaplar altında geçit yapar.
    private func fifty(_ covers: [MPBookCover.Art], at t: Double, _ f: BigFrame) -> some View {
        let roll = BigMotion.roll(at: t)
        let row = MPSize.minTouchHero * 1.6
        return VStack(spacing: MPSpacing.lg) {
            ZStack {
                Text(verbatim: "49").offset(y: -roll * row).opacity(1 - roll)
                Text(verbatim: "50").offset(y: (1 - roll) * row).opacity(roll)
                    .foregroundStyle(MPWorldTone.yellow.deep)
            }
            .font(MP.F.displayXL()).monospacedDigit()
            .foregroundStyle(MPColor.textPrimary)
            .scaleEffect(1.6 * (f.hero > 0 ? 0.8 + 0.2 * f.hero : 0.8))
            .frame(height: row)
            .clipped()
            HStack(spacing: MPSpacing.sm) {
                ForEach(Array(covers.enumerated()), id: \.offset) { i, art in
                    MPBookCover(art: art, width: Self.small * 0.9)
                        .mpHeld(BigMotion.parade(i, at: t), anchor: .bottom)
                }
            }
        }
    }
}

// MARK: - Yıldız katı

/// Yeni kat: yıldızlar tek tek yanar, bir çizgiyle bağlanır, ortada birleşip
/// tek büyük yıldız olur.
struct StarLevelArtMoment: View {
    let level: MPStarLevel
    let t: Double
    let f: BigFrame

    private static let ring: Double = 92
    private static let count = 5

    var body: some View {
        ZStack {
            StarRing(count: Self.count)
                .trim(from: 0, to: BigMotion.line(at: t))
                .stroke(MPWorldTone.yellow.deep, style: StrokeStyle(lineWidth: MP.S.x1, lineCap: .round, lineJoin: .round))
                .frame(width: Self.ring * 2, height: Self.ring * 2)
                .scaleEffect(1 - BigMotion.roll(at: t))
                .opacity(f.hero > 0 ? 0 : 1)
            ForEach(0..<Self.count, id: \.self) { i in
                let p = BigMotion.gather(i, of: Self.count, at: t)
                MPStarMark(size: MP.S.x9)
                    .rotationEffect(.radians(p.angle * 4))
                    .scaleEffect(p.scale)
                    .offset(x: p.x * Self.ring, y: p.y * Self.ring)
            }
            MPStarLevelArt(level: level, size: Self.ring * 1.7)
                .scaleEffect(f.hero)
                .opacity(f.hero > 0 ? 1 : 0)
        }
    }
}

/// Halkadaki yıldızları sırayla bağlayan çizgi.
private struct StarRing: Shape {
    let count: Int
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = Double(min(rect.width, rect.height)) / 2
        for i in 0..<count {
            let slot: Double = Double(i) / Double(count)
            let a: Double = (slot - 0.25) * 2 * Double.pi
            let point = CGPoint(x: rect.midX + cos(a) * r, y: rect.midY + sin(a) * r)
            if i == 0 { p.move(to: point) } else { p.addLine(to: point) }
        }
        return p
    }
}
