import SwiftUI

// Kitaplık renklerim (Faz 9; tepe dünyasında 25 Aralık 2026, Batuhan). Çocuğun son
// üç kitabı tepede durur, Ragi sorar. Bir kovaya dokununca gök o renge döner;
// alınca kova kitapların üstünden boya dökerek geçer.

/// Yıldızla alınan kitaplık renkleri. Her şey fiyatıyla görünür; yetmeyen rengin de
/// önizlemesi serbest, yalnızca fiyatı yazar. Geri sayım, "az kaldı", parayla yıldız
/// yok. Alınan renk kaybolmaz.
struct DecorShopView: View {
    let profile: UserProfile

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var settings = MPSettingsStore.shared
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @State private var wallet = MPStarWallet()
    @State private var selected: MPDecor = .defaultShelf
    /// Çocuğun son üç kitabı; kitabı yoksa boş kapaklar.
    @State private var covers: [MPBookCover.Art] = []
    /// Her yeni alınan renkte kova bir kez döker.
    @State private var pours = 0
    /// Dokunulan kova zıplar; bırakılan yerinde kalır.
    @State private var taps: [String: Int] = [:]
    @State private var cheers = 0
    /// Kova kitapların üstündeyken başka renge geçilmez.
    @State private var pouring = false
    @State private var says = DecorShopView.question
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    private static let question = "Kitapların hangi renk olsun?"

    private var earned: Int { MPStars.score(for: profile, stories: storyManager.stories) }
    private var balance: Int { wallet.balance(earned: earned) }
    private var equipped: MPDecor { wallet.equippedItem(.shelf) }

    var body: some View {
        HillPaperPage(sky: RoomSky(color: selected.tone.hillSky), sceneHeight: 100, spacing: MPSpacing.xl,
                      bottomPadding: MPSpacing.xxxl) {
            header
        } scene: { stage in
            DecorScene(tone: selected.tone, painted: wallet.owns(selected), covers: covers,
                       pours: pours, cheers: cheers, stage: stage)
        } content: {
            action
            pots
            Text("Yıldızlar yalnızca okuyarak kazanılır: her sabah 1, her masal 1. Aldığın süs hep senin.")
                .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .onAppear {
            wallet = MPStarWalletStore().wallet(for: profile.id)
            selected = equipped
            covers = MPStoryGate.visible(storyManager.stories)
                .filter { $0.belongs(to: profile) }
                .sorted { ($0.lastReadAt ?? $0.createdAt) > ($1.lastReadAt ?? $1.createdAt) }
                .prefix(PaintMotion.books.count)
                .map(LibraryShelfModel.coverArt)
        }
    }

    // MARK: - Başlık ve soru

    private var header: some View {
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            HStack(spacing: MPSpacing.md) {
                MPCircleButton(systemImage: "chevron.left", accessibilityLabel: "Geri") { app.router.closeKidPage() }
                if !typeSize.isAccessibilitySize { title }
                Spacer(minLength: 0)
                starCount
            }
            // En büyük yazıda başlık kendi satırında: yanındaki dar yerde sözcük bölünüyordu.
            if typeSize.isAccessibilitySize { title }
            WorldBubble(text: says)
                .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var title: some View {
        Text("Kitaplık renklerim").mpText(.section).foregroundStyle(MP.C.introInk)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }

    private var starCount: some View {
        HStack(spacing: MPSpacing.xxs) {
            MPStarMark(size: MP.S.x5)
            Text(verbatim: "\(balance)").mpText(.cardTitle).monospacedDigit()
                .contentTransition(.numericText(value: Double(balance)))
                .animation(MP.M.gated(MP.M.slow), value: balance)
        }
        .foregroundStyle(MP.C.introInk)
        .padding(.horizontal, MPSpacing.md)
        .frame(minHeight: MPSize.circleButton)
        .background(MP.C.introPaper, in: Capsule())
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(balance) yıldızın var")
    }

    // MARK: - Eylem

    /// Kitapların hemen altında: seçim aşağıda yapılırken düğme hep görünür, altta
    /// sayfayı örten bir şerit yoktur.
    private var action: some View {
        Group {
            if equipped == selected {
                note("Kitapların bu renkte duruyor.")
            } else if wallet.owns(selected) {
                MPButton(title: "Kullan", size: .hero, fullWidth: true, chunky: true) { equip() }
            } else if balance >= price(selected) {
                MPButton(title: "★ \(price(selected)) · Al", size: .hero, fullWidth: true, chunky: true) { buy() }
                    .accessibilityLabel("\(selected.title) rengini \(price(selected)) yıldıza al")
            } else {
                // Fiyat yazılır, eksik sayı yazılmaz: "N yıldız kaldı" dili yok (AGENTS.md).
                note("Bu renk ★ \(price(selected)). Masal okudukça yıldızların birikir.")
            }
        }
        .frame(maxWidth: .infinity, minHeight: MPSize.minTouchHero)
        .padding(.bottom, MP.E.widthLG)
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text).mpText(.supporting).foregroundStyle(MPColor.textPrimary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Kovalar

    private var pots: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: MPSpacing.sm, alignment: .top),
                                 count: typeSize.isAccessibilitySize ? 2 : 4),
                  spacing: MPSpacing.md) {
            ForEach(Array(MPDecor.catalog.enumerated()), id: \.element.id) { index, item in
                Button { choose(item) } label: { pot(item) }
                    .buttonStyle(MPPressStyle())
                    .accessibilityLabel(accessibility(item))
                    .accessibilityAddTraits(item == selected ? .isSelected : [])
                    .accessibilityIdentifier("decor.\(item.id)")
                    .mpArrival(index)
            }
        }
    }

    private func pot(_ item: MPDecor) -> some View {
        let isOn = item == selected
        return VStack(spacing: MPSpacing.xxs) {
            PaintBucket(tone: item.tone)
                .frame(width: PaintBucket.size.width, height: PaintBucket.size.height)
                .mpPose(on: taps[item.id, default: 0], seconds: MP.M.HopBeat.total, anchor: .bottom, pose: MPMoment.hop(at:))
            Text(LocalizedStringKey(item.title)).mpText(.supporting).fontWeight(.bold)
                .foregroundStyle(MPColor.textPrimary)
                .lineLimit(1).minimumScaleFactor(0.7)
            status(item)
                .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.horizontal, MPSpacing.xxs)
        .padding(.vertical, MPSpacing.md)
        .frame(maxWidth: .infinity, minHeight: MPSize.minTouchHero)
        .mpKidSurface(isOn ? MPColor.cardSoft : MPColor.backgroundSurface,
                      edge: isOn ? MPColor.actionPrimary : MPWorldTone.lav.edge, radius: MPRadius.input)
        .padding(.bottom, MP.E.widthLG)
    }

    private func status(_ item: MPDecor) -> Text {
        if equipped == item { return Text("Kitapta") }
        if wallet.owns(item) { return Text("Senin") }
        return Text(verbatim: "★ \(price(item))")
    }

    private func price(_ item: MPDecor) -> Int { item.price(easy: settings.easyPrices) }

    // MARK: - İşler

    private func choose(_ item: MPDecor) {
        guard !pouring else { return }
        MPHaptics.selection()
        selected = item
        taps[item.id, default: 0] += 1
        says = Self.question
    }

    private func buy() {
        guard !pouring,
              case .bought = wallet.buy(selected, earned: earned, easyPrices: settings.easyPrices) else { return }
        wallet.equip(selected)
        MPStarWalletStore().save(wallet, for: profile.id)
        pouring = true
        pours += 1
        let title = MPAppLanguage.interfaceText(selected.title, locale: locale)
        Task { @MainActor in
            // Ses, titreşim ve söz yıldızın kovaya düştüğü ve boyanın bittiği anda.
            if !reduceMotion { try? await Task.sleep(for: .seconds(MP.M.PaintBeat.hit)) }
            MPHaptics.success()
            MPSound.play(.earned)
            if !reduceMotion { try? await Task.sleep(for: .seconds(MP.M.PaintBeat.pourEnd - MP.M.PaintBeat.hit)) }
            says = MPAppLanguage.interfaceFormat("%@ renk senin oldu!", locale: locale, title)
            cheers += 1
            pouring = false
            AccessibilityNotification.Announcement(says).post()
        }
    }

    private func equip() {
        guard !pouring else { return }
        wallet.equip(selected)
        MPStarWalletStore().save(wallet, for: profile.id)
        MPHaptics.tap()
        cheers += 1
    }

    private func accessibility(_ item: MPDecor) -> String {
        if equipped == item { return "\(item.title) renk, kullanılıyor" }
        if wallet.owns(item) { return "\(item.title) renk, senin" }
        return "\(item.title) renk, \(price(item)) yıldız"
    }
}

private extension MPWorldTone {
    /// Seçilen rengin göğü: tepe dünyasının var olan gökleri.
    var hillSky: Color {
        switch self {
        case .lav, .gray: MP.C.World.lilac
        case .pink: MP.C.World.bearSky
        case .yellow: MP.C.World.owlSky
        case .green: MP.C.Creation.learningSky
        case .sky: MP.C.World.hedgehogSky
        case .peach: MP.C.World.catSky
        case .mint: MP.C.World.foxSky
        }
    }
}

// MARK: - Sahne

/// Tepede Ragi ve üç kitap; kitapların altındaki yol alınan renkle boyalıdır.
private struct DecorScene: View {
    let tone: MPWorldTone
    /// Renk çocuğunsa kitaplar boyalı; değilse yalnızca soluk bir önizleme.
    let painted: Bool
    let covers: [MPBookCover.Art]
    let pours: Int
    let cheers: Int
    let stage: RoomStage

    /// Birim: kitabın eni, Ragi'nin boyu ve yeri, kovanın taştığı pay.
    private static let bookWidth: CGFloat = 46
    private static let ragiHeight: CGFloat = 82
    private static let ragiX: CGFloat = -98
    private static let headroom: CGFloat = 170

    var body: some View {
        let u = stage.unit
        ZStack(alignment: .topLeading) {
            MPClock(run: pours, seconds: MP.M.PaintBeat.total) { t in
                Canvas { context, _ in ground(context, at: t) }
            }
            ForEach(PaintMotion.books.indices, id: \.self) { i in
                book(i, width: Self.bookWidth * u)
                    .rotationEffect(.radians(PaintMotion.books[i] / 520), anchor: .bottom)
                    .mpPose(on: cheers, seconds: MP.M.HopBeat.total + Double(i) * 0.08, anchor: .bottom) {
                        MPMoment.hop(at: $0 - Double(i) * 0.08)
                    }
                    .place(foot: stage.spot(CGFloat(PaintMotion.books[i])))
            }
            EndingHeroFigure(hero: .ragi, height: Self.ragiHeight * u, move: cheers)
                .place(foot: stage.spot(Self.ragiX))
            MPClock(run: pours, seconds: MP.M.PaintBeat.total) { t in
                Canvas { context, _ in pour(context, at: t) }
            }
            // `Canvas` sınırının dışına çizemez; yıldız başlıktaki sayaçtan gelir.
            .padding(.top, -Self.headroom * u)
            .allowsHitTesting(false)
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .accessibilityHidden(true)
    }

    private func book(_ i: Int, width: CGFloat) -> some View {
        MPClock(run: pours, seconds: MP.M.PaintBeat.total) { t in
            cover(i, width: width, edge: tone.coverEdge.opacity(0.35))
                .overlay {
                    cover(i, width: width, edge: tone.deep)
                        .mask(alignment: .leading) {
                            Rectangle()
                                .padding(.vertical, -MP.S.x4)
                                .scaleEffect(x: painted ? PaintMotion.paint(i, at: t) : 0, anchor: .leading)
                        }
                }
                .mpHeld(PaintMotion.book(i, at: t), anchor: .bottom)
        }
    }

    @ViewBuilder
    private func cover(_ i: Int, width: CGFloat, edge: Color) -> some View {
        if covers.indices.contains(i) {
            MPBookCover(art: covers[i], width: width, edge: edge)
                .dynamicTypeSize(.large)
        } else {
            Color.clear
                .frame(width: width, height: width * MPBookCover.aspect)
                .mpKidSurface([MPWorldTone.lav, .sky, .mint][i % 3].soft, edge: edge, radius: MPRadius.md)
        }
    }

    /// Ağaçlar ve kitapların altındaki yol.
    private func ground(_ context: GraphicsContext, at t: Double) {
        let u = stage.unit
        for (i, item) in [(CGFloat(-136), CGFloat(0.8)), (130, 0.95)].enumerated() {
            let p = stage.spot(item.0)
            RoomArt.tree(context.placed(p.x, p.y + 2 * u, turn: Double(item.0) / 520, scaleX: item.1 * u),
                         leaf: MP.C.World.leaves[i], trunk: MP.C.World.trunk)
        }
        let style = StrokeStyle(lineWidth: 9 * u, lineCap: .round)
        context.stroke(path(to: 1), with: .color(MP.C.World.ground), style: style)
        let done = painted ? PaintMotion.path(at: t) : 0
        if done > 0 { context.stroke(path(to: done), with: .color(tone.deep), style: style) }
    }

    /// Tepenin yayını izleyen yol, soldan `part` kadar.
    private func path(to part: Double) -> Path {
        var path = Path()
        let steps = 24
        for i in 0...steps {
            let k = part * Double(i) / Double(steps)
            let p = stage.spot(CGFloat(PaintMotion.from + (PaintMotion.to - PaintMotion.from) * k))
            let point = CGPoint(x: p.x, y: p.y + 5 * stage.unit)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }

    /// Kova, akan boya ve yıldız.
    private func pour(_ canvas: GraphicsContext, at t: Double) {
        let f = PaintMotion.frame(at: t)
        let u = stage.unit
        // Başlangıç noktası tepenin doruğu, birim ölçekte.
        let c = canvas.placed(stage.middle, Self.headroom * u + stage.crest, scaleX: u)
        if f.stream > 0 {
            let lip = f.x + PaintMotion.lip
            let foot = Double(stage.drop(stage.middle + CGFloat(lip) * u) / u) + 3
            c.box(CGFloat(lip) - 4 * CGFloat(f.stream), CGFloat(-f.up + 6), 8 * CGFloat(f.stream),
                  CGFloat(f.up - 6 + foot), 4, tone.deep)
            c.oval(CGFloat(lip), CGFloat(foot), 11 * CGFloat(f.stream), 4, tone.deep)
        }
        if f.bucket > 0 {
            // Kova ortasından döner.
            PaintBucket.draw(c.placed(CGFloat(f.x), CGFloat(-f.up), turn: f.tilt, alpha: f.bucket).placed(0, 20), tone: tone)
        }
        if f.star > 0 {
            c.placed(CGFloat(f.starX), CGFloat(-f.starUp), turn: f.spin, alpha: f.star)
                .fill(StarShape().path(in: CGRect(x: -13, y: -13, width: 26, height: 26)),
                      with: .color(MPColor.statusStarIcon))
        }
    }
}

private extension View {
    /// Alt kenarının ortası `foot`'a oturur.
    func place(foot: CGPoint) -> some View {
        Color.clear.frame(width: 0, height: 0)
            .overlay(alignment: .bottom) { fixedSize() }
            .position(foot)
    }
}

/// Boya kovası: kâğıt gövde, ağzında ve yüzünde boya.
private struct PaintBucket: View {
    static let size = CGSize(width: 46, height: 50)
    let tone: MPWorldTone

    var body: some View {
        Canvas { context, size in
            Self.draw(context.placed(size.width / 2, size.height - 3), tone: tone)
        }
        .accessibilityHidden(true)
    }

    /// Dibinin ortası (0, 0); 36 en, 40 boy.
    static func draw(_ c: GraphicsContext, tone: MPWorldTone) {
        var handle = Path()
        handle.addArc(center: CGPoint(x: 0, y: -33), radius: 14, startAngle: .degrees(180), endAngle: .degrees(0),
                      clockwise: false)
        c.stroke(handle, with: .color(MP.C.World.edgeOff), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        var body = Path()
        body.move(to: CGPoint(x: -18, y: -33))
        body.addLine(to: CGPoint(x: 18, y: -33))
        body.addLine(to: CGPoint(x: 14, y: -3))
        body.addQuadCurve(to: CGPoint(x: -14, y: -3), control: CGPoint(x: 0, y: 4))
        body.closeSubpath()
        c.fill(body, with: .color(MP.C.World.stone))
        // Ağızdan taşan üç damla.
        var inside = c
        inside.clip(to: body)
        for (x, length) in [(CGFloat(-11), CGFloat(13)), (0, 21), (11, 10)] {
            inside.box(x - 5.5, -36, 11.5, length + 3, 5.5, tone.deep)
        }
        c.oval(0, -33, 18, 5, tone.deep)
        c.oval(-5, -34, 7, 1.6, MP.C.World.shine)
    }
}
