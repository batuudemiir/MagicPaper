import SwiftUI

/// Açılış perdesi (17 Aralık 2026, Batuhan): mor ekranın ortasında logodaki
/// "MagicPaper" yazısı el yazısıyla yazılır; i'nin noktası olan yıldız en son
/// yaylanarak konar. Ragi, hilal ve alt yazı yok (Batuhan: "sadece MagicPaper
/// yazısı kalsın"). Tanıtım sayfalarının dili: tek doygun mor, beyaz
/// ve sarı, `MP.M.pop`.
///
/// Sistemin lansman ekranı (`Info.plist` → `UILaunchScreen`: `Colors/actionPrimary`)
/// aynı mor; uygulama açılınca kalem hemen yazmaya başlar.
///
/// Yazı vektördür (`WordmarkPaths`, logodan `Tools/make_wordmark_paths.py` ile):
/// harfler dolgu, kalem harflerin orta çizgisini izleyen kalın bir maske; ucunda
/// küçük bir parıltı yürür.
/// Reduce Motion: yazı tek çapraz geçişle belirir; kalem yok.
///
/// Yazı ve kalem markanın ortak kalemidir (`MPPenWriting`): aynı kalem
/// uygulamanın bekleme anlarında da yazar (`MPPenLoader`, `MPPenScribble`).
struct LaunchSplashView: View {
    /// Yazının yazılma süresi (sn).
    static let writing: Double = 0.65

    let reduceMotion: Bool

    @State private var written: CGFloat = 0
    @State private var dotted = false

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let logoW = min(size.width - MPSpacing.screenH * 2, 340)
            let logoH = logoW * WordmarkPaths.aspect
            let center = CGPoint(x: size.width / 2, y: size.height / 2)

            ZStack {
                MP.C.introPurple

                MPHandwrittenWordmark(progress: written, dotted: dotted, reduceMotion: reduceMotion, tone: .onColor)
                    .frame(width: logoW, height: logoH)
                    .position(center)
            }
            .frame(width: size.width, height: size.height)
        }
        .ignoresSafeArea()
        .task { await play() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "MagicPaper"))
        .allowsHitTesting(false)
    }

    private func play() async {
        // İlk kare lansman ekranıyla aynı (düz mor): bir kare bekle, sonra yaz.
        await Task.yield()
        if reduceMotion {
            withAnimation(.easeOut(duration: 0.25)) {
                written = 1
                dotted = true
            }
            return
        }
        do { try await Task.sleep(for: .milliseconds(40)) } catch { return }
        withAnimation(MP.M.pen(Self.writing)) { written = 1 }
        do { try await Task.sleep(for: .milliseconds(Int(Self.writing * 1000) - 80)) } catch { return }
        dotted = true
    }
}

/// Uygulamanın üstünde açılış perdesi: perde oynar, sonra hafifçe büyüyerek
/// çekilir ve altında hazır bekleyen ekran görünür. Her soğuk açılışta bir kez.
struct LaunchSplashCurtain: ViewModifier {
    /// Yazı biter, yıldız konar, bir an durur; sonra perde çekilir. Toplam ~1,2 sn
    /// (18 Aralık 2026, Batuhan: "profesyonel uygulamalardaki kadar").
    static let holdMilliseconds = Int(LaunchSplashView.writing * 1000) + 250

    /// Perde ekranda mı: altındaki ekranın giriş hareketi onu bekler.
    @MainActor static private(set) var isUp = false

    let enabled: Bool
    @State private var visible: Bool
    @State private var leaving = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(enabled: Bool) {
        self.enabled = enabled
        _visible = State(initialValue: enabled)
    }

    func body(content: Content) -> some View {
        content.overlay {
            if visible {
                LaunchSplashView(reduceMotion: reduceMotion)
                    .scaleEffect(leaving && !reduceMotion ? 1.06 : 1)
                    .opacity(leaving ? 0 : 1)
                    .onAppear { Self.isUp = true }
                    .task { await hold() }
            }
        }
    }

    private func hold() async {
        do { try await Task.sleep(for: .milliseconds(reduceMotion ? 500 : Self.holdMilliseconds)) } catch { return }
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : MP.M.base) { leaving = true }
        do { try await Task.sleep(for: .milliseconds(280)) } catch { return }
        visible = false
        Self.isUp = false
    }
}

extension View {
    /// Açılış perdesi (`LaunchSplashView`). İlk kurulumda tanıtım kendi açılışını
    /// aynı perdeyle oynar; orada `enabled` false verilir.
    func launchSplash(enabled: Bool) -> some View {
        modifier(LaunchSplashCurtain(enabled: enabled))
    }
}
