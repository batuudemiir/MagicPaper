import AVFoundation
import SwiftUI

/// "Zil kaçtı": uygulamayı ilk kez açana, sorulardan önce bir kez oynayan çizgi film
/// (25 Aralık 2026). Simit'in zili kaçar, beş arkadaş peşinden gider, sonunda kitabın
/// üstünde bir ad boş kalır. Ragi filmde yoktur; film bitince tepe yükselir, o karşılar.
///
/// Kaynağı ve yeniden üretimi: `docs/INTRO_FILMI.md`.
enum IntroFilm {
    static let resource = "mp_intro_film"
    /// Filmin çizildiği oran. Bundan belirgin geniş ekranda (iPhone SE) kırpılmaz,
    /// altyazı kesilmesin diye bütünüyle sığdırılır.
    static let ratio: CGFloat = 1080.0 / 2340.0

    static var url: URL? { Bundle.main.url(forResource: resource, withExtension: "mp4") }

    /// Saf karar: test edilir. Hareketi Azalt açıkken film hiç başlamaz, sakin karşılama gelir.
    static func plays(firstLaunch: Bool, reduceMotion: Bool, available: Bool) -> Bool {
        firstLaunch && !reduceMotion && available
    }

    @MainActor static func playsNow(firstLaunch: Bool) -> Bool {
        #if DEBUG
        // UI testleri 66 saniye beklemesin; filmin kendi testi `mpIntroFilm` ile açar.
        if MPDebugLaunch.onboardingStill, !MPDebugLaunch.introFilm { return false }
        #endif
        return plays(firstLaunch: firstLaunch, reduceMotion: UIAccessibility.isReduceMotionEnabled,
                     available: url != nil)
    }

    static func gravity(for size: CGSize) -> AVLayerVideoGravity {
        guard size.width > 0, size.height > 0 else { return .resizeAspectFill }
        return size.width / size.height > ratio * 1.05 ? .resizeAspect : .resizeAspectFill
    }
}

/// Filmi bir kez oynatır; bitince, "Geç"e basılınca ya da dosya açılamazsa `onFinish`.
/// Sessize alma anahtarına uyar: ses kapalıysa altyazı filmin içinde.
struct IntroFilmView: View {
    let onFinish: () -> Void

    @State private var player: AVPlayer?
    @State private var finished = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack(alignment: .topTrailing) {
            MP.C.introNight.ignoresSafeArea()
            if let player {
                IntroFilmLayer(player: player)
                    .ignoresSafeArea()
                    .accessibilityElement()
                    .accessibilityLabel("Tanıtım filmi")
            }
            skip
        }
        .statusBarHidden()
        .onAppear(perform: start)
        .onDisappear { player?.pause() }
        .onChange(of: scenePhase) { _, phase in
            guard !finished else { return }
            if phase == .active { player?.play() } else { player?.pause() }
        }
        .task(id: player == nil) { await watch() }
    }

    private var skip: some View {
        Button(action: finish) {
            Text("Geç")
                .mpText(.button)
                .foregroundStyle(MP.C.introPaper)
                .padding(.horizontal, MP.S.x4)
                .frame(minWidth: MPSize.minTouchParent, minHeight: MPSize.minTouchParent)
                .background(MP.C.introNight.opacity(0.6), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(MPPressStyle())
        .padding(.trailing, MP.S.x4)
        .padding(.top, MP.S.x2)
        .accessibilityIdentifier("intro.skip")
    }

    private func start() {
        guard player == nil, !finished else { return }
        guard let url = IntroFilm.url else { return finish() }
        // Ses oturumu öteki seslerle aynı: anahtar sessizdeyse çalmaz, müziği kesmez.
        MPSound.warmUp()
        // Film oynarken masal motoru hazırlanır; karşılama beklemez.
        StoryRuntimeRouter.shared.prewarm()
        let film = AVPlayer(url: url)
        film.actionAtItemEnd = .pause
        film.isMuted = !MPSettingsStore.shared.sounds
        player = film
        if scenePhase != .background { film.play() }
    }

    /// Bitişi ve bozuk dosyayı izler; kimse boş ekranda kalmaz.
    private func watch() async {
        guard let item = player?.currentItem else { return }
        while !Task.isCancelled, !finished {
            let length = item.duration.seconds
            if item.status == .failed || (length.isFinite && item.currentTime().seconds >= length - 0.05) {
                return finish()
            }
            try? await Task.sleep(for: .milliseconds(50))
        }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        player?.pause()
        onFinish()
    }
}

private struct IntroFilmLayer: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.isUserInteractionEnabled = false
        view.playerLayer.player = player
        return view
    }

    func updateUIView(_ view: PlayerView, context: Context) {}

    final class PlayerView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }

        override func layoutSubviews() {
            super.layoutSubviews()
            playerLayer.videoGravity = IntroFilm.gravity(for: bounds.size)
        }
    }
}

/// Filmden karşılamaya geçiş: yeni ekran alttan tepe gibi yükselir.
struct RisingHill: Shape {
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        // Güvenli alanın dışı da açılsın diye çerçeveden büyük; 1'de her yeri örter.
        let area = rect.insetBy(dx: -rect.width * 0.2, dy: -rect.height * 0.2)
        let radius = area.height
        let start = area.maxY, end = area.minY - radius * 0.2
        let top = start + (end - start) * progress
        return Path(ellipseIn: CGRect(x: area.midX - radius, y: top, width: radius * 2, height: radius * 2))
    }
}

extension AnyTransition {
    static var risingHill: AnyTransition {
        .modifier(active: RisingHillClip(progress: 0), identity: RisingHillClip(progress: 1))
    }
}

private struct RisingHillClip: ViewModifier {
    let progress: CGFloat
    func body(content: Content) -> some View { content.clipShape(RisingHill(progress: progress)) }
}
