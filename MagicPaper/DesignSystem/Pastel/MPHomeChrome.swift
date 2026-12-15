// MPHomeChrome.swift
// 11 · Ana sayfa yenilemesi (13 Ekim 2026): illüstrasyonlu sahne, başlık,
// hero kartı, okuma şeridi, mod kartı ve hepsinin ortak kart yüzeyi.
// Tasarım notu: docs/superpowers/specs/2026-10-13-ana-sayfa-yenileme-design.md

import SwiftUI

// MARK: - Kart yüzeyi: sert alt kenar

extension MPWorldTone {
    /// Kartın alt kenarı ve çerçevesi: tonun koyusundan ince bir iz.
    var edge: Color { deep.opacity(0.22) }
    /// Kitaplık kapağının alt kenarı: çocuğun seçtiği renk (`MPDecor`) burada
    /// görünür, bu yüzden `edge`'den belirgin.
    var coverEdge: Color { deep.opacity(0.55) }
}

extension View {
    /// Çocuk alanı kartı: dolgu, ince çerçeve ve altta sert kenar.
    /// Derinlik gölgeden değil bu kenardan gelir (tasarım yasası, `mpEdge`).
    func mpKidSurface(_ fill: Color, edge: Color, radius: CGFloat = MPRadius.card) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return mpEdge(fill: fill, edge: edge, radius: radius, width: MP.E.widthLG)
            .overlay(shape.strokeBorder(edge, lineWidth: 1))
    }
}

// MARK: - Gökyüzü bandı

/// Başlığın arkasındaki bulutlu bant. Uyku saatinde lacivert gece, hilal ve
/// yıldızlar; geçiş yavaş bir çapraz geçiştir. Bulutlar çok yavaş gidip gelir,
/// Reduce Motion açıkken durur. Tamamı süs: erişilebilirlikten gizli.
struct HomeSky: View {
    let isNight: Bool
    var height: CGFloat = 210
    /// Kayan içeriğin içinde durduğunda saat çubuğunun altına ve yukarı
    /// esnemeye taşan düz gökyüzü payı.
    var bleed: CGFloat = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drift = false

    var body: some View {
        VStack(spacing: 0) {
            skyFill.frame(height: bleed)
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                ZStack(alignment: .topLeading) {
                    skyFill
                    if isNight { stars(w: w, h: h).transition(.opacity) }
                    cloud(width: w * 0.30, at: CGPoint(x: w * 0.08, y: h * 0.34), sway: 1)
                    cloud(width: w * 0.36, at: CGPoint(x: w * 0.62, y: h * 0.52), sway: -1)
                    cloud(width: w * 0.16, at: CGPoint(x: w * 0.46, y: h * 0.22), sway: 1)
                }
            }
            .frame(height: height)
        }
        .clipShape(WaveBottom())
        .offset(y: -bleed)
        .animation(MP.M.gated(MP.M.slow), value: isNight)
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(MP.M.ambient) { drift = true }
        }
    }

    private var skyFill: some View {
        ZStack {
            Rectangle().fill(MPWorldTone.lav.soft)
            Rectangle().fill(MPColor.bedtimeSkyTop).opacity(isNight ? 1 : 0)
        }
    }

    private func cloud(width: CGFloat, at origin: CGPoint, sway: CGFloat) -> some View {
        CloudShape()
            .fill(isNight ? MPColor.readerNightWash : MPColor.backgroundSurface)
            .frame(width: width, height: width * 0.42)
            .offset(x: origin.x + (drift ? MP.S.x2 : -MP.S.x2) * sway, y: origin.y)
    }

    private func stars(w: CGFloat, h: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            // Hilal: sarı daireyi gökyüzü renginde ikinci bir daire keser.
            Circle().fill(MPColor.washYellow)
                .overlay(Circle().fill(MPColor.bedtimeSkyTop).offset(x: MP.S.x2 + 3, y: -MP.S.x1))
                .clipShape(Circle())
                .frame(width: 30, height: 30)
                .offset(x: w * 0.52, y: h * 0.36)
            ForEach(Array(Self.starPoints.enumerated()), id: \.offset) { _, p in
                Circle().fill(MPWorldTone.yellow.soft)
                    .frame(width: p.z, height: p.z)
                    .offset(x: w * p.x, y: h * p.y)
            }
        }
    }

    private static let starPoints: [(x: CGFloat, y: CGFloat, z: CGFloat)] = [
        (0.10, 0.16, 3), (0.30, 0.10, 2), (0.52, 0.30, 3), (0.24, 0.46, 2), (0.92, 0.48, 2.5), (0.68, 0.08, 2)
    ]
}

// MARK: - Sahne (illüstrasyonlu başlık)

extension HomeScenePhase {
    /// Görselin en üst satırının rengi: saat çubuğunun altı ve esneme payı.
    var sky: Color {
        switch self {
        case .sabah:  return MPColor.sceneSkyMorning
        case .gunduz: return MPColor.sceneSkyDay
        case .aksam:  return MPColor.sceneSkyEvening
        case .gece:   return MPColor.sceneSkyNight
        }
    }
}

/// Sahnenin üstündeki Ragi: markanın kendi görseli, ayrı katman. Gündüz kitap
/// okur ve yavaşça nefes alır; gece uyur. Açılışta tepeye süzülür, dokununca
/// bir kez zıplar. Reduce Motion açıkken yerinde durur. Süs: erişilebilirlikten gizli.
struct HomeSceneMascot: View {
    let isNight: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    @State private var hop = false

    var body: some View {
        ZStack {
            MascotImage(mascot: .reading, width: 92).opacity(isNight ? 0 : 1)
            MascotImage(mascot: .sleeping, width: 104).opacity(isNight ? 1 : 0)
        }
        .offset(y: hop ? -14 : 0)
        .offset(y: appeared ? 0 : 24)
        .opacity(appeared ? 1 : 0)
        .animation(MP.M.gated(MP.M.slow), value: isNight)
        .contentShape(Rectangle())
        .onTapGesture {
            guard !reduceMotion, !hop else { return }
            MPHaptics.tap()
            withAnimation(MP.M.spring) { hop = true }
            Task {
                try? await Task.sleep(for: .milliseconds(220))
                withAnimation(MP.M.spring) { hop = false }
            }
        }
        .onAppear {
            if reduceMotion { appeared = true; return }
            withAnimation(MP.M.spring.delay(0.15)) { appeared = true }
        }
        .accessibilityHidden(true)
    }
}

/// Başlığın altındaki tek satır: yıldız ve üst üste okunan günler (22 Ekim
/// 2026). Çip ve kutu yok; dokununca Benim köşem açılır (çağıran sarar).
struct HomeStatLine: View {
    let stars: Int
    let streak: Int
    /// Başlığın sağında (13 Kasım 2026): yalnızca sayılar ("12 · 3 gün"),
    /// sığmazsa sağa yaslı alt alta. Sesli okuma tam cümleyi söyler.
    var compact: Bool = false
    /// Gece sahnesinin üstünde (`HomeHeaderScene`): açık yazı.
    var onArt: Bool = false

    var body: some View {
        // Büyük yazıda sığmazsa kesilmez, alt alta düşer.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: MPSpacing.xs) {
                if stars > 0 { starItem }
                if stars > 0 && streak > 0 { Text("·").accessibilityHidden(true) }
                if streak > 0 { streakItem }
            }
            VStack(alignment: compact ? .trailing : .leading, spacing: MPSpacing.xxs) {
                if stars > 0 { starItem }
                if streak > 0 { streakItem }
            }
        }
        .mpText(.footnote)
        .fontWeight(compact ? .bold : nil)
        .foregroundStyle(onArt ? MP.C.textOnArtMuted : MPColor.textSecondary)
        .frame(minHeight: MPSize.minTouchParent)
        .contentShape(Rectangle())
        .animation(MP.M.gated(MP.M.easeOut), value: stars)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([stars > 0 ? "\(stars) yıldız" : nil,
                             streak > 0 ? "\(streak) gün üst üste" : nil]
            .compactMap { $0 }.joined(separator: ", "))
    }

    private var starItem: some View {
        HStack(spacing: MPSpacing.xs) {
            MPStarMark(size: 15).accessibilityHidden(true)
            Text(compact ? "\(stars)" : "\(stars) yıldız")
                .contentTransition(.numericText(value: Double(stars)))
        }
    }

    private var streakItem: some View {
        HStack(spacing: MPSpacing.xs) {
            MPIcon("flame", size: MP.G.sm, weight: .semibold)
                .foregroundStyle(MPWorldTone.peach.deep)
                .accessibilityHidden(true)
            Text(compact ? "\(streak) gün" : "\(streak) gün üst üste")
                .contentTransition(.numericText(value: Double(streak)))
        }
    }
}

/// Ana sayfanın tam genişlik başlık sahnesi (19 Kasım 2026, İrem; 22 Ekim'deki
/// "sahne bu akşamın kartında" kararının yerine). Durum çubuğunun altına kadar
/// uzanan manzara, uyku saatinde gece; selam ve çocuğun adı sahnenin üstünde,
/// ekranın tek Ragi'si sağ altta. Gece yazı açık (`onArt`), gündüz koyu: gündüz
/// göğü açık mavi olduğu için açık yazı 4.5:1'i tutmaz. Karartma (gradient) yok.
/// Alt kenar (22–23 Kasım 2026, İrem; dalga kesiminin yerine): manzaranın kendisi
/// alt kenarda boyanarak sayfanın kâğıdına (`MP.C.homePaper`, #FFF8EE) erir
/// (GPT "Gunduz-Gece-v2"). Kodda geçiş, maske ya da gradient yok.
struct HomeHeaderScene<Header: View>: View {
    var isNight: Bool
    /// Üst güvenli alan: sahne saat çubuğunun altına uzanır, başlık onun altında başlar.
    var topInset: CGFloat = 0
    /// En büyük yazı boyutları (21 Kasım 2026, ANA_SAYFA_HAZIRLIK A5): sahne
    /// kısa bir banda iner, başlık sahnenin üstünde değil altında, kâğıtta durur.
    /// Büyüyen ad ve selam kırpılmaz, okunurluğu resme bağlı kalmaz ve bu
    /// akşamın kartının düğmesi ilk ekrana sığar. Ragi bantta, küçülerek kalır.
    var compact: Bool = false
    /// Günün saatine göre sahne. Verilmezse `isNight`'tan gece ya da gündüz.
    var scene: HomeScenePhase? = nil
    @ViewBuilder var header: Header

    private var shownScene: HomeScenePhase { scene ?? (isNight ? .gece : .gunduz) }

    static var height: CGFloat { 300 }
    /// Kısa bandın yüksekliği (üst güvenli alan hariç).
    static var compactHeight: CGFloat { 120 }

    var body: some View {
        if compact {
            VStack(alignment: .leading, spacing: MPSpacing.lg) {
                band(height: Self.compactHeight + topInset)
                header
                    .padding(.horizontal, MPSpacing.screenH)
            }
        } else {
            ZStack(alignment: .topLeading) {
                band(height: Self.height + topInset)
                header
                    .padding(.top, topInset + MPSpacing.lg)
                    .padding(.horizontal, MPSpacing.screenH)
            }
            .frame(maxWidth: .infinity)
            .frame(height: Self.height + topInset)
            .clipped()
        }
    }

    /// Manzara ve Ragi. Görsel hep alttan hizalı, alt kenarı çimende biter.
    ///
    /// 2 Aralık 2026 (Batuhan: "beyaza geçiş degradesi amatörce"): resmin
    /// altındaki sarıdan kreme boyanmış geçiş kırpıldı, krem bant beyaz
    /// sayfaya dikiş veriyordu. Artık sayfanın beyaz kâğıdı manzaranın üstüne
    /// yuvarlak omuzlarla biner (`MPPaperLip`), alttan açılan bir sayfa gibi; Ragi
    /// ayakları o kenarda durur. Kısa bantta Ragi küçülür.
    private func band(height: CGFloat) -> some View {
        let lip = compact ? MPSpacing.xl : MPRadius.sheet
        return ZStack(alignment: .bottomTrailing) {
            // Görsel `overlay`'de: dolduran (fill) resim yerleşime genişliğini
            // dayatmasın. İlk turda sayfa ekrandan taştı (19 Kasım, CI görüntüsü).
            // 3 Aralık 2026: dört zaman dilimi (`HomeScenePhase`), aynı
            // kadrajın dört ışığı; aralarında yavaş çapraz geçiş.
            ZStack {
                ForEach(HomeScenePhase.allCases, id: \.self) { phase in
                    phase.sky
                        .overlay(alignment: .bottom) {
                            Image(phase.asset).resizable().aspectRatio(contentMode: .fill)
                        }
                        .opacity(phase == shownScene ? 1 : 0)
                }
            }
            .frame(height: height)
            .clipped()
            .animation(MP.M.gated(MP.M.slow), value: shownScene)
            .accessibilityHidden(true)
            MPPaperLip(radius: lip)
            HomeSceneMascot(isNight: isNight)
                .scaleEffect(compact ? 0.7 : 1, anchor: .bottomTrailing)
                .padding(.trailing, MPSpacing.xl)
                // Ayaklar kâğıdın kenarında, birkaç nokta içeride.
                .padding(.bottom, lip - MPSpacing.xs)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Üç tümsekli bulut.
struct CloudShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.addEllipse(in: CGRect(x: r.minX, y: r.midY - r.height * 0.05, width: r.width * 0.5, height: r.height * 0.55))
        p.addEllipse(in: CGRect(x: r.minX + r.width * 0.22, y: r.minY, width: r.width * 0.45, height: r.height * 0.9))
        p.addEllipse(in: CGRect(x: r.minX + r.width * 0.48, y: r.minY + r.height * 0.28, width: r.width * 0.52, height: r.height * 0.62))
        return p
    }
}

/// Alt kenarı yumuşak dalgalı dikdörtgen.
struct WaveBottom: Shape {
    func path(in r: CGRect) -> Path {
        let wave: CGFloat = 26
        var p = Path()
        p.move(to: .zero)
        p.addLine(to: CGPoint(x: r.maxX, y: 0))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - wave * 0.6))
        p.addQuadCurve(to: CGPoint(x: r.width * 0.5, y: r.maxY - wave * 0.4),
                       control: CGPoint(x: r.width * 0.75, y: r.maxY - wave * 1.4))
        p.addQuadCurve(to: CGPoint(x: 0, y: r.maxY - wave * 0.7),
                       control: CGPoint(x: r.width * 0.25, y: r.maxY + wave * 0.4))
        p.closeSubpath()
        return p
    }
}

// MARK: - Hero kartı

/// "Bu akşamın masalı", dört durum (SCREENS.md 11).
///
/// 22 Ekim 2026: sayfanın tepesindeki tam genişlik sahne bu kartın içine
/// taşındı. Üstte manzara (uyku saatinde gece) ve ekranın tek Ragi'si, altta
/// lavanta zeminde masal ve sayfanın tek birincil düğmesi. Ragi küçüldü ama
/// ön planda (16 Ekim kararı, Batuhan 22 Ekim onayı).
struct HomeHeroCard: View {
    /// 13 Kasım 2026: modlar üç satırdan yan yana üç karoya geçince sahne
    /// 130'dan 188'e çıktı (11 Kasım'da üçüncü satır alt çubuğun altında
    /// kaldığı için 130'a inmişti).
    static let sceneHeight: CGFloat = 188
    /// Sahnedeki kapağın ölçüsü (raf kapağıyla aynı oran).
    static let coverSize = CGSize(width: 66, height: 88)
    let state: TonightState
    var isNight: Bool = false
    /// Bu akşamın masalının kapağı: sahnede, Ragi'nin karşısında. Gece sahnesinde yok.
    var cover: (asset: String, focus: ClassicFocus)? = nil
    /// Ana sayfada sahne sayfanın tepesinde (`HomeHeaderScene`, 19 Kasım 2026):
    /// kart sahnesiz, ekranın tek Ragi'si başlıkta kalır.
    var showsScene: Bool = true
    /// Masalın kitap kapağı, metnin solunda (21 Kasım 2026, ANA_SAYFA_HAZIRLIK A6):
    /// okumayan çocuk masalı adından değil kapağından tanır. Sahnesiz kartta
    /// (`showsScene == false`) kullanılır. Yarım masalda kapakta ilerleme halkası.
    var art: MPBookCover.Art? = nil
    var eyebrowOverride: String? = nil
    var buttonTitleOverride: String? = nil
    let onPrimary: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if showsScene { scene }
            VStack(alignment: .leading, spacing: MPSpacing.md) {
                HStack(alignment: .top, spacing: MPSpacing.md) {
                    // En büyük yazıda kapak düşer: öncelik metin ve düğmede (A5).
                    if let art, !showsScene, !typeSize.isAccessibilitySize {
                        MPBookCover(art: art, badge: coverBadge, width: Self.coverSize.width)
                    }
                    VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                        Text(eyebrowOverride ?? eyebrow).mpText(.footnote).fontWeight(.bold).foregroundStyle(MPColor.actionPrimary)
                        Text(title).mpText(.section).foregroundStyle(MPColor.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        if showsSub {
                            Text(sub).mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                MPButton(title: buttonTitleOverride ?? buttonTitle, systemImage: buttonIcon, size: .hero, fullWidth: true, action: onPrimary)
            }
            .padding(MPSpacing.lg)
        }
        .background(MPColor.cardSoft)
        .clipShape(RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous))
    }

    /// Manzara sabit yükseklikte, alttan hizalı: Fısıldayan Orman'da beşli
    /// (Patikadaşlar) çimende durur, kırpılan ağacın tacı ve gök olur (3 Aralık
    /// 2026; önceki köy sahnesi üstten hizalıydı). Gündüz ve gece çapraz
    /// geçişle; Ragi sağ altta.
    private var scene: some View {
        ZStack(alignment: .bottomTrailing) {
            ZStack(alignment: .bottomLeading) {
                MPColor.sceneSkyDay
                Image("Scenes/homeSceneDay").resizable().aspectRatio(contentMode: .fill)
                    .frame(height: Self.sceneHeight, alignment: .bottom).clipped()
                ZStack {
                    MPColor.sceneSkyNight
                    Image("Scenes/homeSceneNight").resizable().aspectRatio(contentMode: .fill)
                        .frame(height: Self.sceneHeight, alignment: .bottom).clipped()
                }
                .opacity(isNight ? 1 : 0)
                if let cover, !isNight {
                    ClassicCoverImage(asset: cover.asset, focus: cover.focus, seed: cover.asset)
                        .frame(width: Self.coverSize.width, height: Self.coverSize.height)
                        .clipShape(RoundedRectangle(cornerRadius: MPRadius.sm, style: .continuous))
                        // Levha düz durur (kitap sayfası kimliği, 2 Aralık 2026).
                        .mpKidSurface(MPColor.backgroundSurface, edge: MPWorldTone.lav.edge, radius: MPRadius.sm)
                        .padding(.leading, MPSpacing.xl)
                        .padding(.bottom, MPSpacing.md)
                        .transition(.opacity)
                }
            }
            .animation(MP.M.gated(MP.M.slow), value: isNight)
            .accessibilityHidden(true)
            HomeSceneMascot(isNight: isNight)
                .scaleEffect(0.8, anchor: .bottomTrailing)
                .padding(.trailing, MPSpacing.lg)
                .padding(.bottom, MPSpacing.sm)
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.sceneHeight)
        .clipped()
    }


    /// En büyük yazıda uyku ve "bugün okudun" durumlarının açıklama cümlesi
    /// düşer: bilgi taşımaz, SE'de üç satıra yayılıp düğmeyi alt çubuğun
    /// arkasına itiyordu (22 Kasım 2026, A5). Yarım masalın sayfası ve günün
    /// masalının süresi kalır.
    private var showsSub: Bool {
        guard typeSize.isAccessibilitySize else { return true }
        switch state {
        case .resume, .unread, .reread: return true
        case .readToday, .bedtime: return false
        }
    }

    /// Yarım masalda kapağın köşesinde ilerleme halkası (dar kapakta yazısız).
    private var coverBadge: MPBookCover.Badge? {
        if case .resume(let progress, _, _) = state, progress > 0 { return .progress(progress) }
        return nil
    }

    private var eyebrow: String { switch state { case .resume: "Kaldığın yerden"; case .unread: "Bu akşamın masalı"; case .reread: "Sevdiğin masal"; case .readToday: "Bugün okudun"; case .bedtime(let t): "Saat \(t)" } }
    private var title: String { switch state { case .resume(_, let t, _): t; case .unread(let t, _), .reread(let t, _): t; case .readToday: "Yarın yeni bir masal var"; case .bedtime: "Uyku masalı zamanı" } }
    // Ücretsiz günün masalı da yazıldıysa (`canWrite == false`) kart kilide
    // götürmez: kitaplığa çağırır. Sayı ve saat yok (21 Kasım 2026, A2).
    private var sub: String { switch state { case .resume(_, _, let m): m; case .unread(_, let m), .reread(_, let m): m; case .readToday(let canWrite): canWrite ? "İstersen bu akşam bir tane daha yazalım." : "Bu akşam kitaplığından bir masal okuyalım."; case .bedtime: "Kısa, sakin bir masalla günü kapatalım." } }
    private var buttonTitle: String { switch state { case .resume: "Okumaya devam et"; case .unread: "Masalı oku"; case .reread: "Tekrar oku"; case .readToday(let canWrite): canWrite ? "Yeni masal yaz" : "Kitaplığına bak"; case .bedtime: "Uyku masalı yaz" } }
    private var buttonIcon: String { switch state { case .resume: "book"; case .unread, .reread: "book"; case .readToday(let canWrite): canWrite ? "wand.and.sparkles" : "books.vertical"; case .bedtime: "moon.fill" } }
}

// MARK: - Bölüm

/// Ana sayfanın bölümü (15 Ekim, Apple düzeni): kalın başlık içeriğin üstünde,
/// sağında isteğe bağlı bağlantı ("Tümü"); içerik doğrudan beyaz zeminde: bölümü
/// panel değil boşluk ayırır (karar: 7 Kasım 2026). Bütün bölüm başlıkları aynı
/// font, boyut ve ağırlıkta (`title3`).
///
/// Köşe yarıçapı kuralı (15 Ekim): büyük yüzeyler (hero, mod kartları)
/// `card`; küçük bilgi kartları (çipler) `input`; içerideki kutular
/// (ikon kareleri, kapaklar) `md`; rozetler hap biçiminde.
struct HomeSection<Leading: View, Content: View>: View {
    let title: String
    /// Başlığın sağında küçük sayaç ("3 / 8"); bağlantıyla birlikte kullanılmaz.
    var note: String? = nil
    var noteSpoken: String? = nil
    var link: (title: String, action: () -> Void)? = nil
    @ViewBuilder var leading: Leading
    @ViewBuilder var content: Content

    var body: some View {
        // Başlık içeriğine yapışık (12), bölümler birbirinden uzak (32,
        // `HomeView`): her bölüm tek bir bütün gibi okunur.
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            MPSectionHeader(title: title, area: .kid, note: note, noteSpoken: noteSpoken,
                            link: link, leading: { leading })
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension HomeSection where Leading == EmptyView {
    init(title: String, note: String? = nil, noteSpoken: String? = nil,
         link: (title: String, action: () -> Void)? = nil, @ViewBuilder content: () -> Content) {
        self.init(title: title, note: note, noteSpoken: noteSpoken, link: link,
                  leading: { EmptyView() }, content: content)
    }
}

// MARK: - Yıldız

/// Markanın yıldızı (imza, 15 Ekim): tek çizim, tek sarı, ince koyu sarı
/// kontur. Yıldız sayacı bunu kullanır. Süs olarak çoğaltılmaz.
struct MPStarMark: View {
    var size: CGFloat

    var body: some View {
        StarShape().fill(MPColor.statusStarIcon)
            .overlay(StarShape().stroke(MPColor.yellowText.opacity(0.45), lineWidth: max(1, size / 24)))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Beş köşeli yıldız şekli.
struct StarShape: Shape {
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY)
        let outer = min(r.width, r.height) / 2, inner = outer * 0.45
        var p = Path()
        for i in 0..<10 {
            let radius = i.isMultiple(of: 2) ? outer : inner
            let angle = Double(i) * .pi / 5 - .pi / 2
            let point = CGPoint(x: c.x + CGFloat(cos(angle)) * radius, y: c.y + CGFloat(sin(angle)) * radius)
            i == 0 ? p.move(to: point) : p.addLine(to: point)
        }
        p.closeSubpath()
        return p
    }
}

// MARK: - Mod kartı (yeni masal)

// MARK: - Giriş

extension View {
    /// Ana sayfa bölümlerinin girişi: uygulama açılışında bir kez, sırayla
    /// hafifçe yukarı kayarak gelir. Sekme değiştirip dönünce tekrarlamaz.
    /// Reduce Motion açıkken yalnızca solma.
    func homeEntrance(_ index: Int) -> some View { modifier(HomeEntrance(index: index)) }
}

private struct HomeEntrance: ViewModifier {
    let index: Int
    /// Açılış başına bir kez.
    @MainActor static var played = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = HomeEntrance.played

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : MP.S.x4)
            .onAppear {
                guard !shown else { return }
                let delay = 0.05 + Double(index) * 0.06
                withAnimation((reduceMotion ? MP.M.easeOut : MP.M.spring).delay(delay)) { shown = true }
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1))
                    HomeEntrance.played = true
                }
            }
    }
}

// MARK: - Mod kartı

/// "Bu akşam nasıl bir masal olsun?" kartının içindeki mod düğmesi: pastel
/// zemin, beyaz kutuda büyük ikon ve mod adı. Kenarsız: kart içinde kart olmaz.
///
/// `badge` öne çıkan modu işaretler (uyku saatinde "Bu akşam"): üst kenara
/// binen etiket ve mor çerçeve. Bilgi yalnızca renkle verilmez, etiket yazılı.
struct HomeModeTile: View {
    let title: String
    let systemImage: String
    let tone: MPWorldTone
    var badge: String? = nil
    /// Yan yana karolar aynı boyda dursun (ana sayfanın mod sırası).
    var fillHeight: Bool = false
    /// Okul öncesi kademe (`KidLevel.little`): simge ve karo büyür, çünkü
    /// çocuk karoyu yazısından değil resminden tanır.
    var large: Bool = false
    let action: () -> Void

    /// Etiketin yüksekliği: yarısı kadar yukarı çıkıp kenara biner (Dynamic Type ile büyür).
    @State private var badgeHeight: CGFloat = 0

    var body: some View {
        Button(action: action) {
            VStack(spacing: MPSpacing.sm) {
                MPIcon(systemImage, size: large ? MP.G.xxl : MP.G.xl, weight: .semibold)
                    .foregroundStyle(tone.deep)
                    .frame(width: large ? MPSize.minTouchHero : MPSize.iconTile,
                           height: large ? MPSize.minTouchHero : MPSize.iconTile)
                    .background(MPColor.backgroundSurface, in: RoundedRectangle(cornerRadius: MPRadius.md, style: .continuous))
                    .accessibilityHidden(true)
                Text(LocalizedStringKey(title)).mpText(.supporting).foregroundStyle(MPColor.textPrimary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, MPSpacing.md)
            .padding(.horizontal, MPSpacing.sm)
            .frame(maxWidth: .infinity, minHeight: large ? MPSize.minTouchHero * 2 : 104,
                   maxHeight: fillHeight ? .infinity : nil)
            .background(tone.soft, in: RoundedRectangle(cornerRadius: MPRadius.input, style: .continuous))
            .overlay {
                if badge != nil {
                    RoundedRectangle(cornerRadius: MPRadius.input, style: .continuous)
                        .strokeBorder(MPColor.actionPrimary, lineWidth: 2)
                }
            }
            .overlay(alignment: .top) {
                if let badge {
                    Text(badge).mpText(.footnote)
                        .foregroundStyle(MPColor.textOnAction)
                        .lineLimit(1)
                        .padding(.horizontal, MPSpacing.sm)
                        .padding(.vertical, MPSpacing.xxs)
                        .background(MPColor.actionPrimary, in: Capsule())
                        // Okuma şeridi gibi tavanlı: etiket ikonu örtmez, mod
                        // adı ve erişilebilirlik etiketi büyümeye devam eder.
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { badgeHeight = $0 }
                        .offset(y: -badgeHeight / 2)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(MPPressStyle())
    }
}

#Preview("Ana sayfa parçaları") {
    ScrollView {
        VStack(spacing: MPSpacing.xl) {
            HomeHeroCard(state: .resume(progress: 0.37, title: "Şehri Kurtaran Gün", meta: "Sayfa 3 / 8")) {}
            HomeHeroCard(state: .unread(title: "Ormandaki Fısıltı", meta: "5 dakika")) {}
            HomeHeroCard(state: .readToday(canWrite: true)) {}
            HomeHeroCard(state: .readToday(canWrite: false)) {}
            HomeHeroCard(state: .bedtime(time: "20.30"), isNight: true) {}
            // Ana sayfadaki hâli: sahnesiz, kapaklı (A6).
            HomeHeroCard(state: .resume(progress: 0.4, title: "Şehri Kurtaran Gün", meta: "Sayfa 3 / 8"),
                         showsScene: false,
                         art: .title("Şehri Kurtaran Gün", tone: .peach, modeSymbol: "tent", worldSymbol: "tree")) {}
            HStack(spacing: MPSpacing.sm) {
                HomeModeTile(title: "Uyku öncesi", systemImage: "moon", tone: .lav) {}
                HomeModeTile(title: "Öğrenelim", systemImage: "sparkles", tone: .mint) {}
                HomeModeTile(title: "Macera", systemImage: "tent", tone: .peach) {}
            }
        }
        .padding(MPSpacing.screenH)
    }
    .background(MPColor.backgroundKid)
}
