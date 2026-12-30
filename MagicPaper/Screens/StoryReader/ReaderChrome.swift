import SwiftUI

/// Okuyucunun kontrolleri (25 Aralık 2026, patika).
///
/// Üstte Kapat ve Aa; altta tepe, üstünde masalın arkadaşı, iki yanında Dinle ve
/// İleri. Geri düğmesi yok: sol kenara dokunmak, kaydırmak, taşa dokunmak geri götürür.
///
/// **Kapat hiç kaybolmaz.** Çıkış yolu çekildiğinde kapatmak isteyen önce sayfaya
/// dokunmak zorunda kalıyordu, o dokunuş da sayfayı çevirebiliyordu. Bir okuma
/// yüzeyi kendini karartabilir; çıkışını karartamaz.
///
/// **İleri de küçük okurda kaybolmaz** (`keepsNext`, 3-6 yaş): okumayı bilmeyen
/// çocuğun sayfa çevirme yolu odur. Öteki kontroller çekilince yalnızca küçülür ve
/// solar. 7-10 yaşta tepe de çekilir, metin tek başına kalır.
///
/// Masalın başlığı burada yok. Kapakta söylendi; sayfanın üstünde tekrar etmesi
/// kitaptan çok uygulama gibi durur.
struct ReaderChrome: View {

    let theme: MP.ReadTheme
    let isFavorite: Bool
    let isSpeaking: Bool
    /// Dinle düğmesi görünür mü: kayıtlı ses ya da cihaz anlatıcısı.
    var canSpeak: Bool = true
    /// Bu sayfayı ailenin sesi okuyacak: düğme bunu söyler (Faz 5).
    var familyVoice: Bool = false
    /// Aa, Dinle ve büyük İleri görünür mü. Kapat bundan bağımsızdır.
    var showsSecondary: Bool = true
    /// Kalp yalnızca kapakta (25 Aralık 2026); okurken Kitaplık'ta.
    var showsFavorite: Bool = false
    /// "Sayfa 2 / 8"; kapak ve kapanış yaprağında `nil`, o zaman tepe de yok.
    var pageLabel: String? = nil
    var canGoNext: Bool = false
    /// Son masal sayfasında ileri düğmesi bayrağa döner: masal sonu.
    var isLastPage: Bool = false
    /// 3-6 yaş: kontroller çekilince İleri kalır.
    var keepsNext: Bool = true
    /// Uyku masalı ya da uyku saati: yıldızlı patika, ay, sessizlik.
    var night: Bool = false
    var companionID: String? = nil
    var friendPages: Set<Int> = []
    var flagPage: Int? = nil
    /// Bu sayfada sorulacak soru var: arkadaşın yanında balon.
    var asks: Bool = false
    var room: ReaderPageRoom? = nil
    /// Resim ekranı kaplıyor: tepenin yerine küçük sayfa noktaları gelir.
    var overPicture = false
    /// Oyun sürerken aynı düğme oyunu kapatır; okunan adı da değişir.
    var closeLabel = "Kapat"
    let onClose: () -> Void
    let onToggleFavorite: () -> Void
    let onToggleSpeech: () -> Void
    let onOpenSettings: () -> Void
    var onNext: () -> Void = {}
    /// Sorunun balonuna dokunuldu; kart balonun yerinden büyür.
    var onAsk: (UnitPoint) -> Void = { _ in }

    /// Sürüklerken görünen önizleme: her masal sayfasının ilk sözcükleri.
    var pagePreviews: [String] = []
    /// Şu anki masal sayfası (0'dan); kapak ve kapanış yaprağında `nil`.
    var pageIndex: Int? = nil
    /// Önizlemenin küçük resmi, varsa.
    var thumbnail: (Int) -> ReaderPage? = { _ in nil }
    var onSeek: (Int) -> Void = { _ in }
    var onTouch: () -> Void = {}
    /// Sürükleme başladı (`true`) ya da bitti: okuyucu bu sırada kontrolleri çekmez.
    var onScrubbing: (Bool) -> Void = { _ in }

    @State private var drag: ReaderDrag?
    @StateObject private var ownRoom = ReaderPageRoom()
    @Environment(\.locale) private var interfaceLocale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalClass

    private var colors: MP.C.Trail { .of(theme) }
    /// Patika görünür: sayfadayız ve ya kontroller açık ya küçük okur.
    private var showsHill: Bool { showsSecondary || keepsNext }

    var body: some View {
        ZStack(alignment: .top) {
            GeometryReader { proxy in
                let path = ReaderPath(size: proxy.size, count: max(pagePreviews.count, 1),
                                      compact: verticalClass == .compact)
                if let pageIndex, let pageLabel {
                    ground(path, safeArea: proxy.safeAreaInsets, page: pageIndex, label: pageLabel)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                }
            }

            HStack(spacing: MPSpacing.sm) {
                roundButton("xmark", label: closeLabel, action: onClose)
                Spacer(minLength: MPSpacing.md)
                if showsSecondary {
                    HStack(spacing: MPSpacing.xs) {
                        if showsFavorite {
                            roundButton(isFavorite ? "heart.fill" : "heart",
                                        label: isFavorite ? "Favorilerden çıkar" : "Favorilere ekle",
                                        tint: isFavorite ? theme.highlight : theme.foreground, action: onToggleFavorite)
                        }
                        Button(action: onOpenSettings) {
                            ReaderPuff(diameter: MP.S.tapMin, face: colors.face, edge: colors.faceEdge) {
                                Text("Aa").font(MP.F.bodyLG(.heavy)).foregroundStyle(theme.foreground)
                                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                                    .minimumScaleFactor(0.5).lineLimit(1).padding(MP.S.x1)
                            }
                        }
                        .buttonStyle(MPPressStyle())
                        .accessibilityLabel("Okuma ayarları")
                    }
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.4).combined(with: .opacity))
                }
            }
            .mpClearsWindowButtons(after: MPSpacing.screenH)
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.top, MPSpacing.xxs)
        }
        .animation(MP.M.gated(night ? MP.M.slow : MP.M.spring), value: showsSecondary)
        .animation(MP.M.gated(MP.M.base), value: theme)
        .animation(MP.M.gated(MP.M.base), value: pageIndex == nil)
        .environment(\.colorScheme, theme.isDark ? .dark : .light)
    }

    // MARK: - Üst

    private func roundButton(_ symbol: String, label: String, tint: Color? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ReaderPuff(diameter: MP.S.tapMin, face: colors.face, edge: colors.faceEdge) {
                MPIcon(symbol, size: MP.G.md, weight: .semibold).foregroundStyle(tint ?? theme.foreground)
            }
        }
        .buttonStyle(MPPressStyle())
        .accessibilityLabel(LocalizedStringKey(label))
    }

    // MARK: - Tepe

    private func ground(_ path: ReaderPath, safeArea: EdgeInsets, page: Int, label: String) -> some View {
        // Tepe tam çekilince arkadaşı da ağaçları da ekranın altına iner.
        let sink = showsHill ? 0 : ReaderPath.clearance(compact: path.compact) + 120 + safeArea.bottom
        return ZStack(alignment: .topLeading) {
            if overPicture {
                if showsSecondary {
                    ReaderPageDots(theme: theme, path: path, page: page, flagPage: flagPage, pageLabel: label, drag: $drag,
                                   onSeek: onSeek, onDragging: onScrubbing)
                        .transition(.opacity)
                }
            } else {
                ReaderHill(theme: theme, path: path, safeArea: safeArea, page: page, night: night, companionID: companionID,
                           friendPages: friendPages, flagPage: flagPage, pageLabel: label, room: room ?? ownRoom, drag: $drag,
                           onSeek: onSeek, onTouch: onTouch, onDragging: onScrubbing)
            }

            if canSpeak, showsSecondary || isSpeaking {
                speechButton
                    .position(path.listenButton)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.3).combined(with: .opacity))
            }

            nextButton
                .position(path.nextButton)

            if asks, drag == nil {
                ReaderAskBalloon(theme: theme, page: page) {
                    let at = askSpot(path, page)
                    onAsk(UnitPoint(x: at.x / max(path.size.width, 1), y: at.y / max(path.size.height, 1)))
                }
                .position(askSpot(path, page))
                .id(page)
            }

            if let drag, !drag.released, pagePreviews.indices.contains(drag.page) {
                preview(drag.page, at: drag.x, path: path)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.7, anchor: .bottom).combined(with: .opacity))
            }
        }
        .frame(width: path.size.width, height: path.size.height, alignment: .topLeading)
        .animation(MP.M.gated(MP.M.spring), value: drag == nil)
        .offset(y: sink)
        .accessibilityHidden(!showsHill)
        .allowsHitTesting(showsHill)
    }

    /// Tam sayfa resimde arkadaş yok; balon sahnenin ortasında değil, ileri düğmesinin üstünde durur.
    private func askSpot(_ path: ReaderPath, _ page: Int) -> CGPoint {
        overPicture ? CGPoint(x: path.nextButton.x, y: path.nextButton.y - MPSize.minTouchHero) : path.balloon(page)
    }

    /// Görünen daire 64 pt, çekilmişken 52; dokunma alanı hep en az 72.
    private var nextButton: some View {
        let full = showsSecondary
        return Button(action: onNext) {
            ReaderPuff(diameter: MPSize.minTouchHero, face: full ? MP.C.Trail.next : colors.rest,
                       edge: full ? MP.C.Trail.nextEdge : colors.restEdge, rim: false) {
                MPIcon(isLastPage ? "flag.checkered" : "chevron.right", size: MP.G.xl, weight: .heavy)
                    .foregroundStyle(isLastPage ? MP.C.Trail.flagLast : MP.C.Trail.onNext)
            }
            .scaleEffect(full ? 1 : 0.82)
            .frame(width: 72, height: 72)
            .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .disabled(!canGoNext)
        .accessibilityLabel(LocalizedStringKey(isLastPage ? "Masalı bitir" : "Sonraki sayfa"))
    }

    private var speechButton: some View {
        Button(action: onToggleSpeech) {
            ReaderPuff(diameter: MPSize.minTouchHero - 4, face: colors.face, edge: colors.faceEdge) {
                MPIcon(isSpeaking ? "pause.fill" : (familyVoice ? "heart.fill" : "play.fill"), size: MP.G.lg,
                       weight: .bold, symbolOnly: true)
                    .foregroundStyle(theme.highlight)
            }
            .frame(width: 72, height: 72)
            .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .accessibilityLabel(LocalizedStringKey(isSpeaking ? "Sesli okumayı duraklat" : (familyVoice ? "Ailenin sesiyle dinle" : "Sesli oku")))
    }

    // MARK: - Önizleme

    private func preview(_ page: Int, at x: CGFloat, path: ReaderPath) -> some View {
        let width = min(280, path.size.width - 32)
        let center = min(max(x, width / 2 + 16), path.size.width - width / 2 - 16)
        let bottom = path.crest - path.friendHeight - 6
        return HStack(spacing: MPSpacing.sm) {
            if let art = thumbnail(page) {
                PageIllustration(fileName: art.imageRef ?? "", label: nil, theme: theme, art: art.art, bleeds: false)
                    .frame(width: 72, height: 72)
                    .id(page)
            }
            VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                Text(verbatim: MPAppLanguage.interfaceFormat("Sayfa %@", locale: interfaceLocale, String(page + 1)))
                    .mpText(.cardTitle).foregroundStyle(theme.highlight)
                Text(pagePreviews[page])
                    .mpText(.footnote).foregroundStyle(theme.foreground)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(MPSpacing.sm)
        .frame(width: width)
        .mpEdge(fill: colors.face, edge: colors.faceEdge, radius: MP.R.card)
        .frame(width: path.size.width, height: max(0, bottom), alignment: .bottom)
        .offset(x: center - path.size.width / 2)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Kalın alt kenarlı yuvarlak düğme yüzü.
struct ReaderPuff<Label: View>: View {
    let diameter: CGFloat
    let face: Color
    let edge: Color
    /// Beyaz kâğıtta beyaz yüz kaybolmasın diye ince çevre çizgisi.
    var rim = true
    @ViewBuilder let label: Label

    var body: some View {
        ZStack {
            Circle().fill(edge).offset(y: MP.E.widthLG)
            Circle().fill(face)
            if rim { Circle().strokeBorder(edge, lineWidth: MP.E.line) }
            label
        }
        .frame(width: diameter, height: diameter)
        .contentShape(Circle())
    }
}

/// Arkadaşın yanındaki soru balonu: sayfa durulduktan bir saniye sonra belirir.
private struct ReaderAskBalloon: View {
    let theme: MP.ReadTheme
    let page: Int
    let action: () -> Void
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let colors = MP.C.Trail.of(theme)
        Button(action: action) {
            Text(verbatim: "?")
                .font(MP.F.displaySM())
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .foregroundStyle(theme.highlight)
                .frame(width: 46, height: 36)
                .background {
                    ZStack {
                        BalloonShape().fill(colors.faceEdge).offset(y: 3)
                        BalloonShape().fill(colors.face)
                        BalloonShape().stroke(colors.faceEdge, lineWidth: MP.E.line)
                    }
                }
                .frame(width: MP.S.tapMin, height: MP.S.tapMin)
                .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .scaleEffect(shown || reduceMotion ? 1 : 0.1, anchor: .bottomLeading)
        .opacity(shown ? 1 : 0)
        .allowsHitTesting(shown)
        .accessibilityLabel("Konuşalım")
        .accessibilityHint("Bu sayfa için birlikte konuşacağınız bir soru açar")
        .task(id: page) {
            try? await Task.sleep(for: .seconds(MP.M.ReaderBeat.balloon))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? MP.M.easeOut : MP.M.jelly) { shown = true }
        }
    }

    private struct BalloonShape: Shape {
        func path(in rect: CGRect) -> Path {
            var tail = Path()
            tail.move(to: CGPoint(x: rect.minX + 8, y: rect.maxY - 12))
            tail.addLine(to: CGPoint(x: rect.minX - 2, y: rect.maxY + 7))
            tail.addLine(to: CGPoint(x: rect.minX + 22, y: rect.maxY - 2))
            tail.closeSubpath()
            return Path(roundedRect: rect, cornerRadius: rect.height / 2, style: .continuous).union(tail)
        }
    }
}
