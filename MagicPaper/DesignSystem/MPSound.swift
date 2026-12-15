import AVFoundation
import UIKit

/// Uygulamanın kısa sesleri (Faz 4). Tek çağrı yüzeyi, `MPHaptics` gibi.
///
/// Ses az ve anlamlı: masal sonu, kazanılan öğe, ciltlenen masal, sayfa ve Ragi'nin
/// selamı. Dosyalar `Tools/make_ragi_sounds.py` ile üretilir.
/// - Sessize alma anahtarına uyar (`ambient`) ve başka uygulamanın sesini kesmez.
/// - Uyku vaktinde ve masal okunurken çalmaz.
/// - Kullanıcı `MPSettingsStore.sounds` ile kapatır.
///
/// Perde-anlam haritası (Faz 13, sabit; `docs/RAGI.md`): bütün notalar tek
/// dizide (Sol majör pentatonik, G5-G6). Yukarı giden nota "tamamlandı" ya da
/// "kazanıldı" demek; aşağı inen nota hiç yok, çünkü hiçbir şey kaybedilmez.
/// Ragi'nin sesi notasız bir cıvıltı (620-1120 Hz), kâğıt notasız bir hışırtı.
/// Yeni bir ses bu haritaya uymuyorsa eklenmez.
///
/// Konum: hafif stereo. Sayfa sağdan sola çevrilir, sesi biraz solda; kazanılan
/// öğe sağ alttaki Odam sekmesine uçar, sesi biraz sağda.
@MainActor
enum MPSound {

    enum Cue: String, CaseIterable {
        case ending = "mp_ending"
        case earned = "mp_earned"
        case ready = "mp_ready"
        case page = "mp_page"
        case ragi = "mp_ragi"
        case lamp = "mp_lamp"
        case twinkle = "mp_twinkle"
        case name = "mp_name"
        case welcome = "mp_welcome"
        case forestAmbience = "mp_forest_ambience"

        /// -1 sol, 1 sağ. Hafif tutulur: kulaklıkta bile yön değil, his.
        var pan: Float {
            switch self {
            case .page: -0.15
            case .earned: 0.2
            case .ending, .ready, .ragi, .lamp, .twinkle, .name, .welcome, .forestAmbience: 0
            }
        }
    }

    private static var players: [Cue: AVAudioPlayer] = [:]
    private static var loop: Cue?
    private static var fade: Task<Void, Never>?
    private static var backgroundObserver: Task<Void, Never>?
    private static var loopGuard: Task<Void, Never>?

    static var isLooping: Bool { loop != nil }

    /// Saf karar: test edilir.
    nonisolated static func shouldPlay(enabled: Bool, bedtime: Bool, speaking: Bool) -> Bool {
        enabled && !bedtime && !speaking
    }

    static func play(_ cue: Cue) {
        guard isAllowed else { return }
        prepareSession()
        guard let player = player(for: cue) else { return }
        player.currentTime = 0
        player.play()
    }

    static func startLoop(_ cue: Cue) {
        guard isAllowed, loop != cue || fade != nil else { return }
        stopLoop()
        prepareSession()
        guard let player = player(for: cue) else { return }
        player.numberOfLoops = -1
        player.volume = 1
        player.currentTime = 0
        if player.play() {
            loop = cue
            loopGuard = Task {
                while !Task.isCancelled {
                    do { try await Task.sleep(for: .seconds(1)) } catch { return }
                    if !isAllowed { stopLoop(); return }
                }
            }
            if backgroundObserver == nil {
                backgroundObserver = Task {
                    for await _ in NotificationCenter.default.notifications(named: UIApplication.didEnterBackgroundNotification) {
                        stopLoop()
                    }
                }
            }
        }
    }

    static func stopLoop(fadeOut: TimeInterval = 0) {
        fade?.cancel()
        fade = nil
        guard let cue = loop, let player = players[cue] else { return }
        if fadeOut > 0 {
            player.setVolume(0, fadeDuration: fadeOut)
            fade = Task {
                do { try await Task.sleep(for: .seconds(fadeOut)) } catch { return }
                stopLoop()
            }
        } else {
            loopGuard?.cancel()
            loopGuard = nil
            player.stop()
            player.numberOfLoops = 0
            player.volume = 1
            loop = nil
        }
    }

    static func stopAll() {
        stopLoop()
        players.values.forEach { $0.stop() }
    }

    private static var isAllowed: Bool {
        let settings = MPSettingsStore.shared
        return shouldPlay(enabled: settings.sounds, bedtime: MPBedtime.isBedtime(settings: settings),
                          speaking: MPSpeech.shared.isSpeaking)
    }

    private static func prepareSession() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    static func fileURL(for cue: Cue) -> URL? {
        Bundle.main.url(forResource: cue.rawValue, withExtension: cue == .forestAmbience ? "wav" : "m4a")
    }

    private static func player(for cue: Cue) -> AVAudioPlayer? {
        if let cached = players[cue] { return cached }
        guard let url = fileURL(for: cue),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.pan = cue.pan
        player.prepareToPlay()
        players[cue] = player
        return player
    }
}
