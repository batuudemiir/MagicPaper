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

// MARK: - Sahne (illüstrasyonlu başlık)

/// Sahnenin üstündeki Ragi: markanın kendi görseli, ayrı katman. Gündüz kitap
/// okur ve yavaşça nefes alır; gece uyur. Açılışta tepeye süzülür, dokununca
/// tepki verir (`MascotTouch`), gece uyanmaz. Reduce Motion açıkken yerinde durur. Süs: erişilebilirlikten gizli.
struct HomeSceneMascot: View {
    let isNight: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        ZStack {
            MascotTouch(mascot: .reading, width: 92).opacity(isNight ? 0 : 1).allowsHitTesting(!isNight)
            MascotTouch(mascot: .sleeping, width: 104).opacity(isNight ? 1 : 0).allowsHitTesting(isNight)
        }
        .offset(y: appeared ? 0 : 24)
        .opacity(appeared ? 1 : 0)
        .animation(MP.M.gated(MP.M.slow), value: isNight)
        .onAppear {
            if reduceMotion { appeared = true; return }
            withAnimation(MP.M.jelly.delay(0.15)) { appeared = true }
        }
        .accessibilityHidden(true)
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
    /// `false`: kart sahnesiz, Ragi'siz.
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
