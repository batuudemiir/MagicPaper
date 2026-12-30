import SwiftUI

/// Bir masalın çıkartması: yuvarlak kâğıt, kalın beyaz kenar, kapağın sanatı.
/// Hafif eğik durur; eğim masalın kimliğinden gelir, her açılışta aynı.
struct StickerView: View {
    let sticker: MPSticker
    var size: CGFloat = 104

    private var tilt: Double {
        let seed = sticker.id.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF }
        return Double(seed % 13) - 6
    }

    var body: some View {
        face
            .frame(width: size, height: size, alignment: .top)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(MPColor.backgroundSurface, lineWidth: size * 0.07))
            .mpShadow(MP.Sh.card)
            .rotationEffect(.degrees(tilt))
            .accessibilityHidden(true)
    }

    private var face: some View { StickerFace(sticker: sticker, width: size, height: size) }
}

/// Çıkartmanın resmi, verilen kutuya kırpılmış: masalın geçtiği yer, resmi yoksa kapak.
/// Başlık kapağında ad kesilmesin diye mod simgesi çizilir; ad zaten yanında yazar.
struct StickerFace: View {
    let sticker: MPSticker
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        if let place = sticker.place.flatMap(PlacePicture.art) {
            Image(uiImage: place).resizable().scaledToFill()
                .frame(width: width, height: height)
                .background(MP.C.Pages.road)
                .clipped()
        } else if case .title(_, let tone, let modeSymbol, let worldSymbol, _, _) = sticker.art {
            ZStack {
                tone.soft
                MPIcon(modeSymbol ?? worldSymbol, size: width * 0.46, weight: .semibold).foregroundStyle(tone.deep)
            }
            .frame(width: width, height: height)
        } else {
            MPBookCover(art: sticker.art, width: width)
                .frame(width: width, height: height, alignment: .top)
                .clipped()
        }
    }
}
