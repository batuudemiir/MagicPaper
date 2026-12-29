// GunlukComponents.swift
// Günlük (FAZ 20) yapı taşları: odak noktalı boyalı kapak, koyu seçimli çip,
// raf başlığı, raf kartı, raf çipi, "Kaldığın yerden" kartı.
// Ekranlar: Gunluk, GunlukRaf, KlasikDetay, SeriKlasik (İrem'in demo canvas'ı).

import SwiftUI

// MARK: - Kapak

/// Original kapaklarında MagicPaper Originals logosu. Çoğu kapakta logo
/// çizimin içinde; çizimde olmayan kapaklar burada, tek yerde listelenir.
/// Yeni bir kapak logosuz gelirse adı buraya eklenir; kapak yeniden logolu
/// çizilince buradan silinir.
enum OriginalCoverBranding {
    static let coversWithoutPrintedLogo: Set<String> = [
        "original-kirmizi-atkidaki-kar-tanesi",
    ]

    static func needsLogo(_ asset: String) -> Bool { coversWithoutPrintedLogo.contains(asset) }
}

/// Boyalı kapak: yüzeyi doldurur, `focus` CSS `object-position` gibi neyin
/// görünür kalacağını seçer. Çizimi henüz gelmemiş kapak düz renkli bir yedek
/// olur (Rapunzel kuralının tek istisnası, `pendingCovers`).
/// Original kapakları cihazdaki dosyadan gelir (`OriginalCovers`).
struct ClassicCoverImage: View {
    let asset: String
    var focus: ClassicFocus = .center
    /// Yedek kapağın rengini seçmek için.
    var seed: String = ""
    /// Büyük sahnede (vitrin, detay, seri): yedek kapak koyu tonda çizilir ki
    /// üstündeki karartma çamurlu bir griye dönmesin.
    var onStage: Bool = false

    var body: some View {
        GeometryReader { geo in
            if let image = UIImage(named: asset) ?? OriginalCovers.image(named: asset) {
                let size = Self.fillSize(image: image.size, frame: geo.size)
                Image(uiImage: image)
                    .resizable()
                    .frame(width: size.width, height: size.height)
                    .offset(x: (geo.size.width - size.width) * focus.x,
                            y: (geo.size.height - size.height) * focus.y)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                    .clipped()
                    .overlay(alignment: .top) {
                        if OriginalCoverBranding.needsLogo(asset) {
                            Image("Brand/originalsLogo")
                                .resizable().scaledToFit()
                                .frame(width: geo.size.width * 0.42)
                                .padding(.top, geo.size.height * 0.045)
                        }
                    }
            } else {
                let tone = Self.fallbackTone(seed)
                // Ana sayfanın dili: pastel ton yalnızca zeminde, simge koyu tonda.
                ZStack {
                    onStage ? tone.deep : tone.soft
                    MPIcon("book.closed", size: min(geo.size.width, geo.size.height) * (onStage ? 0.22 : 0.28),
                           weight: .regular)
                        .foregroundStyle(onStage ? tone.soft : tone.deep)
                        .offset(y: onStage ? -geo.size.height * 0.12 : 0)
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// Çerçeveyi taşmadan dolduran boyut (scaledToFill).
    static func fillSize(image: CGSize, frame: CGSize) -> CGSize {
        guard image.width > 0, image.height > 0 else { return frame }
        let scale = max(frame.width / image.width, frame.height / image.height)
        return CGSize(width: image.width * scale, height: image.height * scale)
    }

    private static let fallbackTones: [MPWorldTone] = [.green, .peach, .sky, .lav, .mint, .pink, .yellow]

    static func fallbackTone(_ seed: String) -> MPWorldTone {
        let sum = seed.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return fallbackTones[abs(sum) % fallbackTones.count]
    }
}

/// Rafta duran kapak: köşe 14; derinlik Ana sayfadaki gibi sert alt kenardan
/// (`mpKidSurface`), gölgeden değil.
struct ClassicCoverTile: View {
    let asset: String
    var focus: ClassicFocus = .center
    var seed: String = ""
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ClassicCoverImage(asset: asset, focus: focus, seed: seed)
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: MPRadius.md, style: .continuous))
            .mpKidSurface(MPColor.backgroundSurface, edge: MPWorldTone.lav.edge, radius: MPRadius.md)
    }
}

// MARK: - Çip

/// Günlük'ün çipi: seçili olan mürekkep rengi, diğerleri gömük lila.
struct GunlukChip: View {
    let title: String
    var isSelected: Bool = false
    /// Sağdaki küçük simge: "Kategoriler"de aşağı ok, süzgeçte çarpı.
    var trailingIcon: String? = nil
    /// Aynı sıradaki çiplerin ortak alanı: seçim yastığı çipten çipe kayar.
    var pillow: Namespace.ID? = nil
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.pageInk) private var ink
    private var rest: Color { ink.isNight ? ink.card : MPColor.backgroundSunken }
    private var chosen: Color { ink.isNight ? ink.action : MPColor.textPrimary }

    var body: some View {
        Button(action: action) {
            HStack(spacing: MPSpacing.xxs) {
                Text(title).mpText(.supporting).lineLimit(1)
                if let trailingIcon {
                    MPIcon(trailingIcon, size: MP.G.xs, weight: .bold).accessibilityHidden(true)
                }
            }
            .foregroundStyle(isSelected ? (ink.isNight ? MP.C.Meadow.ink : MPColor.textOnAction) : ink.title)
            .padding(.horizontal, MPSpacing.md + 2)
            .frame(minHeight: 34)
            .background { ground }
            .contentShape(Capsule().inset(by: -(MP.S.tapMin - 34) / 2))
        }
        .buttonStyle(MPPressStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var ground: some View {
        if let pillow, !reduceMotion {
            Capsule().fill(rest)
            if isSelected {
                Capsule().fill(chosen)
                    .matchedGeometryEffect(id: "pillow", in: pillow)
            }
        } else {
            Capsule().fill(isSelected ? chosen : rest)
        }
    }
}

// MARK: - Kartlar

/// Raftaki öğe: kapak, başlık, ikinci satır.
struct ClassicShelfCard: View {
    let title: String
    let meta: String
    let cover: String
    var focus: ClassicFocus = .center
    let width: CGFloat
    let height: CGFloat
    let action: () -> Void

    @Environment(\.pageInk) private var ink

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: MPSpacing.sm) {
                ClassicCoverTile(asset: cover, focus: focus, seed: title, width: width, height: height)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).mpText(.supporting).foregroundStyle(ink.title)
                        // İki satır, iki satırlık yer ayrılı: rafta kart boyları eşit,
                        // "Kırmızı Başlıklı Kız" da kesilmez (9 Aralık incelemesi).
                        .lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(meta).mpText(.footnote).foregroundStyle(ink.muted)
                        .lineLimit(1)
                }
                .padding(.horizontal, MPSpacing.xxs / 2)
            }
            .frame(width: width, alignment: .leading)
        }
        .buttonStyle(MPPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(meta)")
    }
}

extension ClassicShelfCard {
    init(item: ClassicItem, width: CGFloat, height: CGFloat, action: @escaping () -> Void) {
        self.init(title: item.title, meta: item.meta, cover: item.cover, focus: item.coverFocus,
                  width: width, height: height, action: action)
    }
}

/// "Kaldığın yerden": yatay kırpım, ilerleme çubuğu, kalan süre.
struct ContinueClassicCard: View {
    let item: ClassicsLibrary.InProgress
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: MPSpacing.sm) {
                ClassicCoverImage(asset: item.cover, focus: item.coverFocus, seed: item.title)
                    .frame(width: 252, height: 142)
                    .overlay(alignment: .bottom) {
                        GeometryReader { geo in
                            Capsule().fill(MPColor.backgroundSurface.opacity(0.6))
                                .overlay(alignment: .leading) {
                                    Capsule().fill(MPColor.textPrimary)
                                        .frame(width: geo.size.width * item.fraction)
                                }
                        }
                        .frame(height: 4)
                        .padding(.horizontal, MPSpacing.md)
                        .padding(.bottom, MPSpacing.sm + 2)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: MPRadius.md, style: .continuous))
                    .mpKidSurface(MPColor.backgroundSurface, edge: MPWorldTone.lav.edge, radius: MPRadius.md)
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.title).mpText(.supporting).foregroundStyle(MPColor.textPrimary).lineLimit(1)
                    Text("Kaldığın yerden").mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                }
                .padding(.horizontal, MPSpacing.xxs / 2)
            }
            .frame(width: 252, alignment: .leading)
        }
        .buttonStyle(MPPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(item.title), kaldığın yerden devam et")
        .accessibilityHint("Kaldığın yerden devam eder")
    }
}

/// Yatay kaydırılan raf.
///
/// `inset` verilmezse ekran kenarından kenarına kayar (çip satırı). Bir
/// `GunlukSection` kartının içindeyken kartın iç boşluğuyla başlar ve kartın
/// kenarında kesilir: kart içinde kart görünmez, kenar temiz kalır.
struct GunlukRow<Content: View>: View {
    var spacing: CGFloat = 14
    var inset: CGFloat? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        if let inset {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: spacing) { content() }
                    .padding(.horizontal, inset)
                    // Kapakların sert alt kenarı kesilmesin.
                    .padding(.bottom, MP.E.widthLG + MPSpacing.xxs)
            }
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: spacing) { content() }
                    .padding(.horizontal, MPSpacing.screenH)
                    .padding(.vertical, MPSpacing.xxs)
            }
            .scrollClipDisabled()
            .padding(.horizontal, -MPSpacing.screenH)
        }
    }
}

// MARK: - Bölüm

/// Günlük'ün bölümü: `MPSectionHeader` başlığı, altında isteğe bağlı kısa bir
/// cümle ve sağda "Tümü"; raf ekran kenarına kadar kayar (karar: 7 Kasım 2026,
/// önceden kart içinde kart).
struct GunlukSection<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var action: (() -> Void)? = nil
    /// Başlığın yerine logo (MagicPaper Originals rafı).
    var titleArt: Image? = nil
    @ViewBuilder var content: Content

    var body: some View {
        // Kart yok (kart içinde kart olurdu): bölümü boşluk ayırır, başlık
        // bütün çocuk bölümleriyle aynı (`MPSectionHeader`).
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            MPSectionHeader(title: title, subtitle: subtitle, area: .kid,
                            link: action.map { (title: "Tümü", action: $0) }, titleArt: titleArt,
                            leading: { EmptyView() }, trailing: { EmptyView() })
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Raf kapıları

/// Raf çipi: başlığın hemen altında, rafın simgesi ve adı. Bütün raflar tek
/// satırda, sayfanın en üstünde bulunur (13 Kasım 2026: bulunabilirlik).
struct GunlukShelfChip: View {
    let title: String
    let symbol: String
    let tone: MPWorldTone
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: MPSpacing.xs) {
                MPIcon(symbol, size: MP.G.sm, weight: .semibold)
                    .foregroundStyle(tone.deep)
                    .accessibilityHidden(true)
                Text(title).mpText(.supporting).foregroundStyle(MPColor.textPrimary)
                    .lineLimit(1)
            }
            .padding(.horizontal, MPSpacing.lg)
            .frame(minHeight: MPSize.chipHeightKid)
            .background(tone.soft, in: Capsule())
            .contentShape(Capsule().inset(by: -(MP.S.tapMin - MPSize.chipHeightKid) / 2))
        }
        .buttonStyle(MPPressStyle())
    }
}

// MARK: - Yerleşim

/// Alt barın (Ana sayfa · Günlük · Yarat · Kitaplık · Köşem) kapladığı yükseklik.
/// Günlük `NavigationStack` içinde durduğu için kök görünümdeki alt bar
/// boşluğu (`safeAreaInset`) kaydırma alanına ulaşmıyor; sayfalar bu kadar
/// alt boşlukla biter ki son kart barın altında kalmasın.
/// iOS 26'da sistemin sekme çubuğu (`ContentView.systemKidTabs`) kendi
/// boşluğunu her sekmenin kaydırmasına verir; yalnızca nefes payı kalır.
enum GunlukLayout {
    static var bottomClearance: CGFloat {
        return MPSize.kidTabBarHeight + MPSize.minTouchKid
    }
}


/// Günlük'ün tek dolgun düğmesi: düz mor, sert alt kenar (butonda gradient yok).
struct GunlukPrimaryButton: View {
    let title: String
    var systemImage: String = "play"
    let action: () -> Void

    var body: some View {
        MPButton(title: title, systemImage: systemImage, fullWidth: true, action: action)
    }
}

/// Sahnenin tepesindeki geri ve paylaş düğmeleri: beyaz daire, sert kenar.
struct GunlukStageButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            MPIcon(systemImage, size: MP.G.md, weight: .semibold)
                .foregroundStyle(MPColor.textPrimary)
                .frame(width: MPSize.circleButton, height: MPSize.circleButton)
                .mpKidSurface(MPColor.backgroundSurface, edge: MPWorldTone.lav.edge,
                              radius: MPSize.circleButton / 2)
                .contentShape(Circle().inset(by: -4))
        }
        .buttonStyle(MPPressStyle())
        .accessibilityLabel(label)
    }
}

// MARK: - Raf simgesi

/// Rafın Ana sayfa dilindeki simge kutusu: pastel zemin, koyu simge.
extension ClassicShelf {
    var symbol: String {
        switch self {
        case .orijinal:  return "sparkle"
        case .klasikler: return "crown"
        case .anadolu:   return "building.columns"
        case .fabllar:   return "sparkles"
        case .seriler:   return "bookmark"
        case .uyku:      return "moon"
        case .besDakika: return "clock"
        case .hayvanlar: return "tree"
        case .sesli:     return "speaker.wave.2"
        }
    }

    var tone: MPWorldTone {
        switch self {
        case .orijinal:  return .yellow
        case .klasikler: return .lav
        case .anadolu:   return .peach
        case .fabllar:   return .mint
        case .seriler:   return .yellow
        case .uyku:      return .sky
        case .besDakika: return .pink
        case .hayvanlar: return .green
        case .sesli:     return .lav
        }
    }
}

// MARK: - Kenardan geri

/// Sekme yığınları gezinme çubuğunu gizliyor (kendi başlığımız var); UIKit bu
/// durumda kenardan kaydırarak geri dönmeyi kapatır. Yığında geri dönülecek
/// sayfa varken hareketi yeniden açar.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}
