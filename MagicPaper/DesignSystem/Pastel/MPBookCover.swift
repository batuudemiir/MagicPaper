// MPBookCover.swift
// Kitaplığın tek kapağı (karar 20 Ekim 2026; başlık kapağı 21 Ekim 2026).
//
// Kitaplıkta iki tür kitap yan yana durur: Günlük'ün boyalı klasikleri ve
// çocuğun kendi masalları. Klasikler Günlük'teki kapaklarıyla durur. Kendi
// masalının kapağında başlık ve masala eşlik eden arkadaş yer alır.
// Bütünlük biçimden gelir: hepsi Günlük rafının ölçüsünde (128 × 176 oranı),
// aynı köşe ve aynı sert alt kenarla. Tek rozet yeri vardır: boyalı kapakta sağ
// üst, başlık kapağında sol alt (üstte masalın adı yazar). Öncelik yarım → bölüm → favori.

import SwiftUI
import UIKit

struct MPBookCover: View {
    enum Art: Equatable {
        /// Boyalı ya da illüstrasyon kapak.
        case image(String, focus: ClassicFocus = .center)
        /// Başlık kapağı ve çıkartma için masalın işaretleri.
        case title(String, tone: MPWorldTone, modeSymbol: String?, worldSymbol: String,
                   companionID: String? = nil, world: MP.World? = nil)
    }

    enum Badge: Equatable {
        case progress(Double)
        case episode(Int, of: Int)
        case favorite
    }

    let art: Art
    var badge: Badge? = nil
    let width: CGFloat
    /// Alt kenarın rengi. Kitaplıkta çocuğun yıldızla aldığı renk (`MPDecor`);
    /// `nil` sistemin lavanta kenarı.
    var edge: Color? = nil
    /// Sağ üstte asılı ayracın payı: başlık onun altına girmez.
    var ribbonRoom: CGFloat = 0

    /// Bu genişliğin altında "Yarım" rozeti yazısız, yalnızca halka.
    static let wideBadgeWidth: CGFloat = 120

    /// Günlük rafının kapak oranı (128 × 176).
    static let aspect: CGFloat = 176.0 / 128.0

    var body: some View {
        artwork
            .frame(width: width, height: width * Self.aspect)
            .clipped()
            .overlay(alignment: art.badgeCorner) {
                if let badge { badgeView(badge).padding(MPSpacing.xs) }
            }
            .clipShape(RoundedRectangle(cornerRadius: MPRadius.md, style: .continuous))
            .mpKidSurface(MPColor.backgroundSurface, edge: edge ?? MPWorldTone.lav.edge, radius: MPRadius.md)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var artwork: some View {
        switch art {
        case let .image(name, focus):
            ClassicCoverImage(asset: name, focus: focus, seed: name)
        case let .title(title, tone, _, _, companionID, world):
            TitleCoverFace(title: title, tone: tone, companionID: companionID, world: world,
                           trailingRoom: ribbonRoom)
        }
    }

    @ViewBuilder
    private func badgeView(_ badge: Badge) -> some View {
        switch badge {
        case let .progress(fraction):
            HStack(spacing: MPSpacing.xxs) {
                ZStack {
                    Circle().stroke(MPColor.ringTrack, lineWidth: 2.5)
                    Circle().trim(from: 0, to: fraction)
                        .stroke(MPColor.actionPrimary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                .frame(width: MP.G.xs, height: MP.G.xs)
                // Dar kapakta (Kitaplık'ın üç sütunu) yalnızca halka: yazı
                // kapağın üst yarısını örtüyordu. Sesli okuma "yarım" der.
                if width >= Self.wideBadgeWidth { Text("Yarım").mpText(.footnote) }
            }
            .foregroundStyle(MPColor.textPrimary)
            .padding(.horizontal, width >= Self.wideBadgeWidth ? MPSpacing.sm : MPSpacing.xxs)
            .padding(.vertical, MPSpacing.xxs)
            .background(MPColor.backgroundSurface, in: Capsule())
        case let .episode(number, total):
            // Açıklamasız "2/5" yerine geniş kapakta "2. bölüm" (9 Aralık incelemesi);
            // dar kapakta sığan kısa hâl.
            Text(width >= Self.wideBadgeWidth ? "\(number). bölüm" : "\(number)/\(total)")
                .mpText(.footnote)
                .monospacedDigit()
                .foregroundStyle(MPColor.textPrimary)
                .padding(.horizontal, MPSpacing.sm)
                .padding(.vertical, MPSpacing.xxs)
                .background(MPColor.backgroundSurface, in: Capsule())
        case .favorite:
            MPIcon("heart.fill", size: MP.G.xs, weight: .bold)
                .foregroundStyle(MPWorldTone.pink.deep)
                .frame(width: MP.G.xs + MPSpacing.md, height: MP.G.xs + MPSpacing.md)
                .background(MPColor.backgroundSurface, in: Circle())
        }
    }
}

extension MPBookCover.Art {
    /// Başlık kapağında rozet sol alta iner: sağ üstte adın son harflerini örtüyordu.
    var badgeCorner: Alignment { showsTitle ? .bottomLeading : .topTrailing }

    /// Kapak masalın adını taşıyor mu.
    var showsTitle: Bool {
        if case .title = self { return true }
        return false
    }
}

extension MPWorldTone {
    /// Kapak başlığının rengi: büyük metin için zemine karşı en az 3:1.
    /// Sarı ve yeşilin koyu tonu açık zeminde yetmiyor (2.0 ve 3.0).
    var coverTitle: Color {
        switch self {
        case .yellow: return MPColor.yellowText
        case .green, .mint: return MPColor.greenText
        default: return deep
        }
    }
}

/// Kitap kartı ve okuyucu aynı yüzü kullanır: dünyanın boyalı kapağı ve üstteki
/// sakin gökte masalın adı (10 Aralık çizim paketi). Dünyası bilinmeyen kapakta
/// kâğıt katmanları ve arkadaş portresi.
struct TitleCoverFace: View {
    let title: String
    let tone: MPWorldTone
    let companionID: String?
    var world: MP.World? = nil
    /// Başlığın sağında en az bu kadar boşluk kalır.
    var trailingRoom: CGFloat = 0

    private var painted: UIImage? {
        world.flatMap { UIImage(named: "Covers/cover-world-\($0.rawValue)") }
    }

    private var portrait: UIImage? {
        companionID.flatMap(CompanionPortraitCatalog.assetName(for:)).flatMap { UIImage(named: $0) }
    }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let inset = size.width < 90 ? MPSpacing.xs : MPSpacing.md
            let portraitSize = min(size.width * 0.54, size.height * 0.43)
            ZStack(alignment: .bottomTrailing) {
                MPColor.glowDawnBase

                if let painted {
                    Image(uiImage: painted)
                        .resizable()
                        .scaledToFill()
                        .frame(width: size.width, height: size.height)
                        .clipped()
                        .accessibilityHidden(true)
                } else {
                    RoundedRectangle(cornerRadius: MP.R.lg)
                        .fill(MPColor.glowGold)
                        .frame(width: size.width, height: size.height * 0.36)
                        .rotationEffect(.degrees(-12))
                        .offset(x: size.width * 0.18, y: size.height * 0.09)

                    RoundedRectangle(cornerRadius: MP.R.lg)
                        .fill(tone.soft)
                        .frame(width: size.width, height: size.height * 0.33)
                        .rotationEffect(.degrees(12))
                        .offset(x: -size.width * 0.25, y: size.height * 0.11)

                    if let portrait {
                        Image(uiImage: portrait)
                            .resizable()
                            .scaledToFit()
                            .frame(width: portraitSize, height: portraitSize, alignment: .bottomTrailing)
                            .padding(inset)
                            .accessibilityHidden(true)
                    }
                }

                Text(title)
                    .font(size.width >= MPBookCover.wideBadgeWidth ? MP.F.displayLG() : MP.F.displaySM())
                    .foregroundStyle(MPColor.glowNightBase)
                    .multilineTextAlignment(.leading)
                    .lineLimit(4)
                    .minimumScaleFactor(0.5)
                    // Kapaktaki ad kitabın resmi; okunacak ad kartın etiketinde.
                    .accessibilityHidden(true)
                    .accessibilityIdentifier("bookCover.title")
                    .frame(width: max(0, size.width - inset - max(inset, trailingRoom)),
                           height: max(0, size.height * (painted == nil ? 0.57 : 0.40) - inset * 2),
                           alignment: painted == nil ? .leading : .topLeading)
                    .padding(inset)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .frame(width: size.width, height: size.height)
            .clipped()
        }
    }
}
