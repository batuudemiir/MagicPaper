import SwiftUI

// İlk açılışın çıkartmaları (karar: 12 Aralık 2026, Batuhan). Renkli zeminin üstünde
// yüzen, hafif eğik, beyaz kenarlı parçalar: çip, konuşma balonu, kitap kapağı,
// arkadaş madalyonu, ay ve parıltı. Hepsi süs: sözü taşıyanlar dışında
// `accessibilityHidden`. Eğiklik yalnızca burada; uygulamanın geri kalanında levha düz durur.

/// Dört köşeli parıltı.
struct IntroSparkle: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        let w = r * 0.22
        var path = Path()
        path.move(to: CGPoint(x: c.x, y: c.y - r))
        path.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: CGPoint(x: c.x + w, y: c.y - w))
        path.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: CGPoint(x: c.x + w, y: c.y + w))
        path.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: CGPoint(x: c.x - w, y: c.y + w))
        path.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: CGPoint(x: c.x - w, y: c.y - w))
        path.closeSubpath()
        return path
    }
}

/// Hilal ay: dolu daireden kaydırılmış ikinci daire çıkarılır.
struct IntroCrescent: Shape {
    func path(in rect: CGRect) -> Path {
        let d = min(rect.width, rect.height)
        let disc = Path(ellipseIn: CGRect(x: rect.midX - d / 2, y: rect.midY - d / 2, width: d, height: d))
        let bite = d * 0.84
        let cut = Path(ellipseIn: CGRect(x: rect.midX - bite / 2 + d * 0.3, y: rect.midY - bite / 2 - d * 0.2,
                                         width: bite, height: bite))
        return disc.subtracting(cut)
    }
}

struct IntroMoon: View {
    let diameter: CGFloat
    var body: some View {
        IntroCrescent()
            .fill(MP.C.introMoon)
            .frame(width: diameter, height: diameter)
            .accessibilityHidden(true)
    }
}

/// Beyaz kapsül çip: renkli simge + kısa söz.
struct IntroChip: View {
    let symbol: String
    let text: String
    var tint: Color = MP.C.introPurple

    var body: some View {
        HStack(spacing: MPSpacing.sm) {
            MPIcon(symbol, size: MP.G.md, weight: .bold)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            Text(LocalizedStringKey(text))
                .mpText(.cardTitle)
                .foregroundStyle(MP.C.introInk)
                .lineLimit(1)
        }
        .padding(.horizontal, MPSpacing.lg)
        .padding(.vertical, MPSpacing.md)
        .background(MP.C.introPaper, in: Capsule())
        .mpShadow(MP.Sh.lifted)
    }
}

/// Beyaz konuşma balonu, kuyruğu sağ altta (Ragi'ye doğru).
struct IntroBubble: View {
    let text: String
    var body: some View {
        Text(LocalizedStringKey(text))
            .mpText(.cardTitle)
            .foregroundStyle(MP.C.introInk)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, MPSpacing.lg)
            .padding(.vertical, MPSpacing.md)
            .background(MP.C.introPaper, in: RoundedRectangle(cornerRadius: MPRadius.input, style: .continuous))
            .overlay(alignment: .bottomTrailing) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(MP.C.introPaper)
                    .frame(width: 16, height: 16)
                    .rotationEffect(.degrees(45))
                    .offset(x: -MPSpacing.xxl, y: MPSpacing.sm - 2)
                    .accessibilityHidden(true)
            }
            .mpShadow(MP.Sh.lifted)
            .frame(maxWidth: 220, alignment: .leading)
    }
}

/// Çocuğun adının yazdığı kitap kapağı: orman resmi, üstte Baloo başlık, beyaz çerçeve.
struct IntroBookCard: View {
    let name: String
    let width: CGFloat

    var body: some View {
        let height = width * 4 / 3
        introCachedImage(name: IntroImageCache.coverAsset)
            .resizable()
            .scaledToFill()
            .frame(width: width, height: height)
            .overlay(alignment: .top) {
                // Yerelleştirme görünümün diline göre ("Elif'in masalı" / "Elif’s story").
                Text("\(name)'in masalı")
                    .font(MP.F.displayHeavy(width * 0.13))
                    .foregroundStyle(MP.C.introInk)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, width * 0.08)
                    .padding(.top, width * 0.1)
                    .contentTransition(.opacity)
                    .id(name)
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
            }
            .clipShape(RoundedRectangle(cornerRadius: MPRadius.md, style: .continuous))
            .padding(width * 0.035)
            .background(MP.C.introPaper, in: RoundedRectangle(cornerRadius: MPRadius.md + width * 0.035, style: .continuous))
            .mpShadow(MP.Sh.lifted)
            .accessibilityHidden(true)
    }
}

/// Arkadaşın yuvarlak madalyonu: pastel daire, portre, kalın beyaz kenar.
struct IntroFriendSticker: View {
    let asset: String
    let tone: MPWorldTone
    let diameter: CGFloat

    var body: some View {
        introCachedImage(name: asset)
            .resizable()
            .scaledToFill()
            .frame(width: diameter * 1.08, height: diameter * 1.08)
            .offset(y: diameter * 0.06)
            .frame(width: diameter, height: diameter)
            .background(tone.soft)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(MP.C.introPaper, lineWidth: max(4, diameter * 0.05)))
            .mpShadow(MP.Sh.lifted)
            .accessibilityHidden(true)
    }
}

/// Anlatıcı sayfasının yuvarlak etiketi ("15 dk").
struct IntroMinutesBadge: View {
    let text: String
    let diameter: CGFloat
    var body: some View {
        Circle()
            .fill(MP.C.introYellow)
            .overlay(
                Circle()
                    .strokeBorder(MP.C.introInk.opacity(0.25), style: StrokeStyle(lineWidth: 2, dash: [5, 5]))
                    .padding(diameter * 0.07)
            )
            .overlay(
                Text(LocalizedStringKey(text))
                    .font(MP.F.displayHeavy(diameter * 0.26))
                    .foregroundStyle(MP.C.introInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(diameter * 0.12)
            )
            .frame(width: diameter, height: diameter)
            .mpShadow(MP.Sh.lifted)
            .accessibilityHidden(true)
    }
}

/// Önceden çözülmüş resim varsa o, yoksa katalogdaki (`IntroImageCache`).
@MainActor
private func introCachedImage(name: String) -> Image {
    if let ready = IntroImageCache.shared.image(name) { return Image(uiImage: ready) }
    return Image(decorative: name)
}
