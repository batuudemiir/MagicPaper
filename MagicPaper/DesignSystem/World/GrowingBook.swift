import SwiftUI

/// Çocuğun kitabı: tek kalın şekil. Her cevap üstüne bir şey ekler: ad etikete,
/// yaş mühre (kitap kalınlaşır), arkadaş kapağa. Alt kenarı `height`in altıdır.
struct GrowingBook<Cover: View>: View {
    /// Etiketteki yazı ("Elif'in"); boşsa yerini soluk bir çizgi tutar.
    var label = ""
    let width: CGFloat
    var color: Color = MP.C.introPurple
    /// Yaş mührü ("5-6"); `nil` mühür yok.
    var seal: String?
    /// 0 ince, 1 ve üstü kalın.
    var thickness: CGFloat = 0
    @ViewBuilder var cover: () -> Cover

    static func height(width: CGFloat) -> CGFloat { width * 1.32 }

    var body: some View {
        let h = Self.height(width: width)
        let g = width * 0.09 + thickness * width * 0.07
        let round = width * 0.1
        ZStack {
            RoundedRectangle(cornerRadius: round, style: .continuous)
                .fill(MP.C.introNight)
                .offset(x: g * 0.9, y: g * 0.5)
            RoundedRectangle(cornerRadius: width * 0.07, style: .continuous)
                .fill(MP.C.introPaper)
                .frame(height: h - 6)
                .overlay(alignment: .trailing) { pageLines(gap: g) }
                .offset(x: g * 0.7, y: g * 0.25)
            RoundedRectangle(cornerRadius: round, style: .continuous)
                .fill(color)
                .overlay { cover() }
                .overlay(alignment: .leading) {
                    Rectangle().fill(MP.C.World.ground).frame(width: width * 0.09)
                }
                .clipShape(RoundedRectangle(cornerRadius: round, style: .continuous))
                .overlay(alignment: .top) { plate(h) }
                .overlay(alignment: .bottomTrailing) { stamp }
        }
        .frame(width: width, height: h)
        // Kapaktaki yazı resmin parçası: kitapla birlikte büyür, yazı boyutuyla değil.
        .dynamicTypeSize(.large)
        .accessibilityHidden(true)
    }

    private func pageLines(gap: CGFloat) -> some View {
        HStack(spacing: gap * 0.22) {
            ForEach(0..<2, id: \.self) { _ in
                Rectangle().fill(MP.C.World.stone).frame(width: 1)
            }
        }
        .padding(.vertical, width * 0.08)
        .padding(.trailing, gap * 0.16)
    }

    private func plate(_ h: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: width * 0.05, style: .continuous)
            .fill(MP.C.introPaper)
            .frame(width: width * 0.78, height: h * 0.2)
            .overlay {
                if label.isEmpty {
                    Capsule().fill(MP.C.World.stone).frame(width: width * 0.54, height: h * 0.035)
                } else {
                    Text(verbatim: label)
                        .font(.custom(MP.F.body, size: width * 0.145).weight(.heavy))
                        .foregroundStyle(MP.C.introInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.3)
                        .padding(.horizontal, width * 0.04)
                }
            }
            .offset(x: width * 0.03, y: h * 0.09)
    }

    @ViewBuilder private var stamp: some View {
        if let seal {
            Circle()
                .fill(MP.C.introStar)
                .frame(width: width * 0.34, height: width * 0.34)
                .overlay {
                    Text(verbatim: seal)
                        .font(.custom(MP.F.body, size: width * 0.125).weight(.heavy))
                        .foregroundStyle(MP.C.introInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                .rotationEffect(.degrees(7))
                .offset(x: width * 0.05, y: width * 0.03)
                .transition(.scale(scale: 2.2).combined(with: .opacity))
        }
    }
}

extension GrowingBook where Cover == EmptyView {
    init(label: String = "", width: CGFloat, color: Color = MP.C.introPurple, seal: String? = nil, thickness: CGFloat = 0) {
        self.init(label: label, width: width, color: color, seal: seal, thickness: thickness) { EmptyView() }
    }
}

/// Kitabın kapağındaki arkadaş: alttan bakar, kapağa sığar.
struct BookFriend: View {
    let friend: WorldFriend
    let bookWidth: CGFloat

    var body: some View {
        let limit = bookWidth * 0.86
        let tall = GrowingBook<EmptyView>.height(width: bookWidth) * 0.6
        let wide = FriendFigure.width(of: friend, height: tall)
        VStack {
            Spacer(minLength: 0)
            FriendFigure(friend: friend, height: tall * min(1, limit / wide), lively: false)
        }
        .frame(maxWidth: .infinity)
    }
}
