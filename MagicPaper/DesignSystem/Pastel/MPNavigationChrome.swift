// MPNavigationChrome.swift
// Kid tab bar (Ana sayfa · Masallar · Kitaplık · Profil + ayrı Masal yaz dairesi), parent tab bar (Özet · Güvenlik · Ayarlar),
// kid tab header, top bar, parent header.
// Screens: AnaSayfa, Kutuphane, BosKitaplik, InternetYok (kid tab bar); EbeveynPaneli,
// IcerikGuvenligi, Ayarlar (parent tab bar).

import SwiftUI

enum KidTab: Hashable { case home, gunluk, library, corner }

/// Çocuk modunun alt çubuğu (13 Kasım 2026, Batuhan): dört sekme içeriğin
/// üstünde yüzen cam bir kapsülde, "Masal yaz" yanında ayrı, marka renginde
/// sert kenarlı bir dairede (cam değil; adı VoiceOver'da ve basılı tutunca
/// okunur). Masal yazma ekranı dairenin içinden büyüyerek açılır (`mpZoomSource`).
///
/// Bütün sürümlerde bu çubuk (9 Aralık 2026, Batuhan: "4 sekme ve masal yaz
/// butonu"). iOS 26'da kapsülün camı sistemin Liquid Glass'ı (`mpGlassSurface`
/// → `glassEffect`). Sistemin `TabView`'ı denendi (26 Kasım): "Masal yaz"
/// telefonda ayrı daire değil beşinci sekme olarak dizildi, üstüne konan mor
/// daire yazıyı örttü; o yol kaldırıldı.
///
/// Seçili sekmenin ikonu dolar, ikon ve adı marka renginde olur, arkasında
/// lavanta bir yastık durur; diğerleri çizgi ve ikincil mürekkepte. Yastık
/// tek parça: sekmeden sekmeye kayar (Hareketi Azalt'ta yer değiştirir). Seçim renkle birlikte
/// dolu şekil ve mercekle de belli. Zıplama, ölçek ya da yaylanma yok.
/// Sürükleyerek seçme (22 Ekim 2026, iOS 26 sekme çubuğu gibi): parmak
/// çubuğun üstünde kayarken mercek parmağı izler, bırakılan yer seçilir.
/// "Masal yaz" dairesi de buna dahil: parmak dairede bırakılırsa masal yazma
/// açılır. Kayarken titreşim, zıplama ya da parlama yok; titreşim yalnızca
/// seçim bitince (`ContentView`'daki seçimle). Dokunarak seçme ve VoiceOver
/// düğmelerle aynen çalışır.
///
/// `ContentView.kidRoot` bunu `mpFloatingBar` ile yerleştirir.
struct KidTabBar: View {
    @Binding var selection: KidTab
    let onCreate: () -> Void
    /// Masal yazma ekranının yakınlaşma kaynağı; `nil` ise olağan geçiş.
    var zoom: Namespace.ID? = nil
    var showsCreateLabel = false
    /// Dairenin ekrandaki yeri: "Masal yaz" sıçrayışı oradan başlar.
    var onCreateFrame: (CGRect) -> Void = { _ in }
    /// Daire sıçrarken çubuktaki yeri boş kalır.
    var hidesCreate = false
    /// Kitaplık simgesinin ekrandaki yeri: biten masalın kitabı oraya uçar.
    var onLibraryFrame: (CGRect) -> Void = { _ in }
    /// Artınca Kitaplık simgesi zıplar: kitap vardı.
    var libraryArrivals = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Uygulama içi dil seçimi (`MPAppLanguage`): sistem dilinden bağımsız.
    @Environment(\.locale) private var interfaceLocale

    /// Sürüklemenin hedefi: bir sekme ya da Masal yaz dairesi.
    private enum Target: Hashable {
        case tab(KidTab)
        case create
    }

    /// Hedeflerin çubuk içindeki çerçeveleri (parmağın altında ne var).
    @State private var frames: [Target: CGRect] = [:]
    /// Sürüklerken parmağın altındaki hedef; mercek onu gösterir.
    @State private var hovered: Target?
    /// Yastığın uzayarak kaymaları ve sekme başına simge zıplamaları.
    @State private var slides = 0
    /// Ana sayfanın gecesinde cam daha açık tonda durur; öbür sekmeler hep gündüz.
    @State private var isNight = KidNight.isNight()
    @State private var hops: [KidTab: Int] = [:]
    @ObservedObject private var stickerNews = MPStickerNews.shared
    @ObservedObject private var badgeNews = MPBadgeNews.shared

    /// Profil'de bir kez sessiz nokta: taze çıkartma ya da yeni rozet/kat.
    private var cornerNews: String? {
        let child = ProfileManager.shared.currentProfile?.id
        if stickerNews.isFresh(child) { return "yeni çıkartma" }
        if badgeNews.hasDot(child) { return "yeni rozet" }
        return nil
    }

    private static let space = "kidTabBar"

    /// Kimlik: `ContentView` aynı adla yakınlaşma hedefini işaretler.
    static let createZoomID = "masalYaz"

    /// Çubuğun yüksekliği (`MPSize.kidTabBarHeight` bunun üstüne alt boşluğu ekler).
    private let barHeight: CGFloat = MP.S.tapMin + MP.S.x4
    /// Dairenin çapı: sert kenarıyla birlikte kapsül kadar yüksek.
    private var createSize: CGFloat { barHeight - MP.E.width }
    /// Sekmelerin yerleri: tek yastık seçili olanınkine oturur.
    @Namespace private var pad
    static let createSymbol = "wand.and.sparkles"

    private struct Item {
        let tab: KidTab
        let label: String
        let symbol: String
    }

    private let items: [Item] = [
        Item(tab: .home,    label: "Ana sayfa", symbol: "house"),
        Item(tab: .gunluk,  label: "Masallar",  symbol: "book"),
        Item(tab: .library, label: "Kitaplık",  symbol: "books.vertical"),
        Item(tab: .corner,  label: "Profil",    symbol: "person.crop.circle"),
    ]

    var body: some View {
        HStack(spacing: MP.S.x3) {
            HStack(spacing: 0) {
                ForEach(items, id: \.tab) { tab($0) }
            }
            // Tek yastık: sekmeden sekmeye kayar, dokununca yolda uzar.
            .background {
                Capsule(style: .continuous).fill(MPColor.cardSoft)
                    .mpPose(on: slides, seconds: MP.M.StretchBeat.total, pose: MPMoment.stretch(at:))
                    .matchedGeometryEffect(id: litTab, in: pad, isSource: false)
            }
            .padding(MP.S.x1)
            .frame(height: barHeight)
            .mpGlassSurface(in: Capsule(style: .continuous), isNight: isNight && selection == .home)
            // Sürüklerken yastık parmağı düz izler: uzama ve zıplama yok.
            .animation(MP.M.gated(hovered == nil ? MP.M.spring : MP.M.easeOut), value: litTab)
            .onChange(of: litTab) { _, _ in if hovered == nil { slides += 1 } }
            .onChange(of: selection) { _, tab in hops[tab, default: 0] += 1 }
            .onChange(of: libraryArrivals) { _, _ in hops[.library, default: 0] += 1 }

            createButton
        }
        .mpKidNight($isNight)
        .coordinateSpace(.named(Self.space))
        .mpGesture(dragToSelect, simultaneous: true) { hovered = nil }
        // VoiceOver ve arayüz testleri için sistem sekme çubuğu gibi okunur.
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)

        // Sistem sekme çubuğu gibi: yazı en fazla xLarge büyür, daha büyük
        // boyutta basılı tutunca büyük içerik görüntüleyici adı gösterir.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.horizontal, MP.S.x5)
    }

    /// Çubuğun üstünde kaydırarak seçme. Kısa dokunuşlar düğmelere kalır
    /// (en az 8 punto hareket). Parmak başladığı hedefte bırakılırsa seçimi
    /// yine düğme yapar: iki kez seçilip "yeniden seç" (en üste kaydır)
    /// tetiklenmesin.
    private var dragToSelect: some Gesture {
        DragGesture(minimumDistance: MP.S.x2, coordinateSpace: .named(Self.space))
            .onChanged { value in
                let target = target(at: value.location)
                if target != hovered { hovered = target }
            }
            .onEnded { value in
                let end = target(at: value.location)
                let start = target(at: value.startLocation)
                hovered = nil
                guard let end, end != start else { return }
                switch end {
                case .tab(let tab): selection = tab
                case .create: onCreate()
                }
            }
    }

    /// Parmağın altındaki hedef. Çubuğun dikeyde biraz dışına taşan parmak
    /// da sayılır; yatayda en yakın hedef değil, gerçekten altındaki.
    private func target(at point: CGPoint) -> Target? {
        frames.first { _, frame in
            frame.insetBy(dx: 0, dy: -MP.S.x6).contains(point)
        }?.key
    }

    /// Mercek: sürüklerken parmağın altında, değilken seçili sekmede.
    private func isLit(_ target: Target) -> Bool {
        if let hovered { return hovered == target }
        if case .tab(let tab) = target { return tab == selection }
        return false
    }

    /// Yastığın durduğu sekme: sürüklerken parmağın altındaki, değilken seçili.
    /// Parmak dairedeyken ya da hedeflerin arasındayken yastık yerinde kalır.
    private var litTab: KidTab {
        if case .tab(let tab) = hovered { return tab }
        return selection
    }

    /// Masal yaz: sekmelerin yanında, marka renginde sert kenarlı daire. Sekme
    /// değil, eylem; adı VoiceOver'da ve basılı tutunca okunur.
    private var createLabel: String {
        MPAppLanguage.interfaceText("Masal yaz", locale: interfaceLocale)
    }

    private var createButton: some View {
        Button(action: onCreate) {
            VStack(spacing: 0) {
                MPIcon(Self.createSymbol, size: showsCreateLabel ? MP.G.sm : MP.G.lg,
                       weight: .semibold, symbolOnly: true)
                if showsCreateLabel {
                    Text(verbatim: createLabel).mpText(.footnote).fontWeight(.bold)
                        .dynamicTypeSize(...DynamicTypeSize.large)
                        // Daire ortasında dar: yazı kenara değmesin.
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .padding(.horizontal, MPSpacing.xs)
                }
            }
                .foregroundStyle(MP.C.textOnBrand)
                .frame(width: createSize, height: createSize)
                .mpEdge(fill: MP.C.brand, edge: MP.C.brandEdge, radius: createSize / 2)
                // Sürüklerken parmak dairedeyse ince bir halka: bırakınca açılır.
                .overlay {
                    Circle().strokeBorder(MP.C.textOnBrand.opacity(isLit(.create) ? 0.7 : 0),
                                          lineWidth: MP.E.width)
                        .animation(MP.M.gated(MP.M.easeOut), value: isLit(.create))
                }
                .padding(.bottom, MP.E.width)
                .contentShape(Circle())
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                    frames[.create] = $0
                }
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { onCreateFrame($0) }
                .opacity(hidesCreate ? 0 : 1)
        }
        .buttonStyle(MPPressStyle(.highlight))
        .mpZoomSource(Self.createZoomID, in: reduceMotion ? nil : zoom)
        .accessibilityLabel(createLabel)
        .accessibilityIdentifier("kidTab.Masal yaz")
        .accessibilityShowsLargeContentViewer {
            MPIcon(Self.createSymbol, size: MP.G.lg, weight: .bold, symbolOnly: true)
            Text(verbatim: createLabel)
        }
    }

    private func tab(_ item: Item) -> some View {
        let on = litTab == item.tab
        let selected = selection == item.tab
        return Button { selection = item.tab } label: {
            VStack(spacing: 0) {
                MPIcon(on ? "\(item.symbol).fill" : item.symbol, size: MP.G.md,
                       weight: on ? .semibold : .medium, symbolOnly: true)
                    // Hareketi Azalt'ta dolgu animasyonsuz değişir.
                    .contentTransition(reduceMotion ? .identity : .opacity)
                    .frame(height: MP.S.x6)
                    .mpPose(on: hops[item.tab, default: 0], seconds: MP.M.HopBeat.total, anchor: .bottom,
                            pose: MPMoment.hop(at:))
                    // Düzen 10: taze çıkartma, Odam'da bir kez sessiz nokta.
                    .overlay(alignment: .topTrailing) {
                        if item.tab == .corner && cornerNews != nil {
                            Circle().fill(MPWorldTone.lav.edge)
                                .frame(width: MP.S.x2, height: MP.S.x2)
                                .offset(x: MP.S.x1)
                                .accessibilityHidden(true)
                        }
                    }
                Text(LocalizedStringKey(item.label))
                    .font(MP.F.caption(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(on ? MP.C.brand : MP.C.textMuted)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .matchedGeometryEffect(id: item.tab, in: pad)
            .contentShape(Capsule(style: .continuous))
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                frames[.tab(item.tab)] = $0
            }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                if item.tab == .library { onLibraryFrame($0) }
            }
        }
        .buttonStyle(MPPressStyle(.highlight))
        .accessibilityLabel(item.tab == .corner ? cornerNews.map { "\(item.label), \($0)" } ?? item.label : item.label)
        .accessibilityAddTraits(selected ? .isSelected : [])
        // Arayüz testleri sekmeyi adıyla bulur; sayfa başlığıyla karışmasın.
        .accessibilityIdentifier("kidTab.\(item.label)")
        .accessibilityShowsLargeContentViewer {
            MPIcon("\(item.symbol).fill", size: MP.G.lg, weight: .bold, symbolOnly: true)
            Text(LocalizedStringKey(item.label))
        }
    }
}

/// Çocuk sekmelerinin tek başlığı (karar: 7 Kasım 2026): başlık solda, sekmenin
/// kendi denetimi sağda. Üst ve yan boşluk sayfanın: üstte `MPSpacing.lg`, yanda
/// `screenH`.
struct MPKidTabHeader<Accessory: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let title: String
    /// Başlığın üstündeki küçük satır (Ana sayfa'nın selamı).
    var eyebrow: String? = nil
    /// Başlık boyalı sahnenin üstünde mi (Masallar vitrini): açık yazı.
    var onArt: Bool = false
    /// Sağdaki denetim (Masallar'ın araması).
    @ViewBuilder var accessory: Accessory
    private let ink = HomeInk.day

    var body: some View {
        // Üste hizalı ve sabit satır yüksekliği: selamlı başlık daha uzun olsa
        // da sağdaki denetim aynı hizada durur.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: MPSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .top, spacing: MPSpacing.sm))
        return layout {
            VStack(alignment: .leading, spacing: 0) {
                if let eyebrow {
                    Text(LocalizedStringKey(eyebrow)).mpText(.supporting)
                        .foregroundStyle(onArt ? MP.C.textOnArtMuted : ink.muted)
                }
                Text(LocalizedStringKey(title)).mpText(.cover).foregroundStyle(onArt ? MP.C.textOnArt : ink.title)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                    .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.7)
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(minHeight: MPSize.headerAvatar)
            .accessibilityElement(children: .combine)
            if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: MPSpacing.sm) }
            accessory
                .frame(minHeight: MPSize.headerAvatar)
        }
    }
}

extension MPKidTabHeader where Accessory == EmptyView {
    init(title: String, eyebrow: String? = nil) {
        self.init(title: title, eyebrow: eyebrow) { EmptyView() }
    }
}


/// Başlık arkasındaki düz bant (Paywall, Seri): alt köşeleri yuvarlak. Gradient yok (Design law).
struct HeaderWash: View {
    var height: CGFloat = 170
    var color: Color = MPWorldTone.lav.soft
    var body: some View {
        color
            .frame(height: height)
            .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 34, bottomTrailingRadius: 34))
            .ignoresSafeArea(edges: .top)
    }
}

/// Centered title with optional back / trailing buttons and subtitle ("Çocuk profili · 1 / 2").
struct MPTopBar<Trailing: View>: View {
    let title: String
    var subtitle: String? = nil
    var onBack: (() -> Void)? = nil
    /// Geri dairesinin dolgusu; lavanta zemin üstünde kaybolmasın diye değişir.
    var backFill: Color = MPColor.actionSoft
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack(spacing: 10) {
            if let onBack { MPCircleButton(systemImage: "chevron.left", accessibilityLabel: "Geri", fill: backFill, action: onBack) } else { Color.clear.frame(width: MPSize.circleButton, height: MPSize.circleButton) }
            VStack(spacing: 0) {
                Text(LocalizedStringKey(title)).mpText(.section).foregroundStyle(MPColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle { Text(LocalizedStringKey(subtitle)).mpText(.footnote).foregroundStyle(MPColor.textSecondary) }
            }
            .frame(maxWidth: .infinity)
            // `EmptyView` çerçeve almaz; yer tutucu olmazsa başlık sağa kayar.
            ZStack {
                Color.clear.frame(width: MPSize.circleButton, height: 0)
                trailing
            }
        }
        .frame(minHeight: 46)
    }
}

extension MPTopBar where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil, onBack: (() -> Void)? = nil) {
        self.init(title: title, subtitle: subtitle, onBack: onBack) { EmptyView() }
    }
}

/// Bottom sheet chrome (Masal aksiyonları, Okuma ayarları): present with
/// `.sheet { ... .presentationDetents([.medium, .large]).presentationCornerRadius(MPRadius.sheet).presentationBackground(MPColor.backgroundKid) }`.
/// The grabber is the system one (`.presentationDragIndicator(.visible)`); title = `.mpText(.section)`.
