import SwiftUI

/// Giriş ve onay sayfalarının üst bandı (23 Aralık 2026, onboarding v2): aynı mor gök
/// ve aynı tepe, ama durgun. Burası ebeveynin alanı: Ragi, arkadaş hareketi, ses ve
/// titreşim yok. İlk masaldan sonra çocuğun kitabı tepenin üstünde durur. Tepe
/// sayfanın kâğıdına dönüşür; bandın altı `MPColor.backgroundKid`.
struct IntroSceneBand: View {
    /// Tepede duracak kitap; `nil` boş tepe.
    var book: FirstBook?
    var height: CGFloat = 240

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    @State private var appeared = false

    private var shown: Bool { appeared || reduceMotion || holdsStill }

    var body: some View {
        let height = typeSize.isAccessibilitySize ? self.height * 0.7 : self.height
        GeometryReader { proxy in
            let geometry = HillGeometry(size: proxy.size)
            // Tepenin kenarı bandın altında biter: sayfanın kâğıdı düz devam eder.
            let top = 2 * height - geometry.rimY(x: 0, top: height)
            let width = min(proxy.size.width * 0.27, (top - MP.S.x9) / 1.4)
            ZStack(alignment: .topLeading) {
                HillWorld(top: top + (shown ? 0 : 60), turn: 0, sky: MP.C.introPurple, hill: MPColor.backgroundKid,
                          plants: false, lowSky: true, lively: false)
                if let book {
                    ZStack {
                        GroundShadow(width: width * 1.05)
                            .position(x: width / 2, y: GrowingBook<EmptyView>.height(width: width))
                        GrowingBook(label: OnboardingCopy.owned(book.childName, locale: locale), width: width,
                                    color: book.friend?.color ?? MP.C.introPurple, thickness: 1.2) {
                            if let friend = book.friend { BookFriend(friend: friend, bookWidth: width) }
                        }
                    }
                    .frame(width: width, height: GrowingBook<EmptyView>.height(width: width))
                    .scaleEffect(shown ? 1 : 0.7, anchor: .bottom)
                    .opacity(shown ? 1 : 0)
                    .position(x: proxy.size.width / 2,
                              y: top + MP.S.x1 - GrowingBook<EmptyView>.height(width: width) / 2)
                }
            }
        }
        .frame(height: height)
        .animation(MP.M.gated(MP.M.slow), value: appeared)
        .onAppear { appeared = true }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// İlk masalın kitabı: çocuğun adı ve masaldaki arkadaş.
struct FirstBook: Equatable {
    let childName: String
    let friend: WorldFriend?

    /// Karşılamada yazılan ilk masal; yoksa `nil`.
    @MainActor
    static var current: FirstBook? {
        guard let child = ProfileManager.shared.currentProfile ?? ProfileManager.shared.profiles.first else { return nil }
        let id = UserDefaults.standard.string(forKey: FirstRunView.firstStoryIDKey).flatMap(UUID.init(uuidString:))
        guard let story = StoryGenerationManager.shared.stories.first(where: { $0.id == id }) else { return nil }
        return FirstBook(childName: child.name, friend: WorldFriend(companionID: story.origin?.companionID))
    }
}
