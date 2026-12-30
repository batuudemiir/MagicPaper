import AVFoundation
import UIKit
import UserNotifications

/// Uygulamanın kısa sesleri (Faz 4). Tek çağrı yüzeyi, `MPHaptics` gibi.
///
/// Ses az ve anlamlı: masal sonu, kazanılan öğe, ciltlenen masal, sayfa ve Ragi'nin
/// selamı, abonelik ekranı. Dosyalar `Tools/make_ui_sounds.py`
/// (yumuşak synth ve kâğıt) ve `Tools/make_ragi_sounds.py` ile üretilir.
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
        /// Aynı hışırtının iki benzeri: `play(.page)` üçünü sırayla çalar.
        case page2 = "mp_page_2"
        case page3 = "mp_page_3"
        /// Abonelik ekranında plan seçimi.
        case pick = "mp_pick"
        case premium = "mp_premium"
        case sticker = "mp_sticker"
        /// Abonelik ekranı: açılıştaki hışırtı ve arkadaki kısık döngü.
        case paywall = "mp_paywall"
        case paywallMusic = "mp_paywall_music"
        /// Listem'e eklenince; çıkarınca ses yok.
        case heart = "mp_heart"
        /// Oyunda bir daha dene.
        case retry = "mp_retry"
        case ragi = "mp_ragi"
        case lamp = "mp_lamp"
        case twinkle = "mp_twinkle"
        case name = "mp_name"
        case welcome = "mp_welcome"
        case forestAmbience = "mp_forest_ambience"
        /// Zil ezgisi oyunu: büyük, orta ve küçük zil.
        case bellLow = "mp_bell_low"
        case bellMid = "mp_bell_mid"
        case bellHigh = "mp_bell_high"

        /// Döngüler PCM: AAC başına ve sonuna boşluk ekler, dikiş duyulur.
        var fileExtension: String { self == .forestAmbience || self == .paywallMusic ? "wav" : "m4a" }

        /// -1 sol, 1 sağ. Hafif tutulur: kulaklıkta bile yön değil, his.
        var pan: Float {
            switch self {
            case .page, .page2, .page3: -0.15
            case .earned: 0.2
            case .bellLow: -0.2
            case .bellHigh: 0.2
            case .ending, .ready, .pick, .premium, .sticker, .paywall, .paywallMusic, .heart, .retry, .ragi, .lamp, .twinkle, .name, .welcome, .forestAmbience, .bellMid: 0
            }
        }
    }

    /// Bildirim sesleri: uygulama çalmaz, iOS çalar (`UNNotificationSound`).
    /// Linear PCM .caf olmalı; dosya bulunmazsa iOS kendi sesini çalar.
    enum Notice: String, CaseIterable {
        case story = "mp_notify_story.caf"
        case trial = "mp_notify_trial.caf"

        var sound: UNNotificationSound { UNNotificationSound(named: UNNotificationSoundName(rawValue)) }
    }

    private static var pageTurns = 0

    /// Saf karar: kaçıncı çevirmede hangi sayfa sesi.
    nonisolated static func pageCue(turn: Int) -> Cue { [.page, .page2, .page3][turn % 3] }

    private static var players: [Cue: AVAudioPlayer] = [:]
    /// Arka planda hazırlanan sesler: aynı dosya iki kez açılmaz.
    private static var loading: Set<Cue> = []
    /// Hazırlanırken çalınması istenen sesler (hazır olunca bir kez çalar).
    private static var pendingPlay: Set<Cue> = []
    private static var pendingLoop: Cue?
    /// Ses oturumu bir kez kurulur (16 Aralık 2026, akıcılık): her seste
    /// `setCategory` + `setActive` ses sunucusuna eşzamanlı çağrıydı ve sayfa
    /// çevrilirken ana iş parçacığını tutuyordu.
    private static var sessionReady = false
    private static let audioQueue = DispatchQueue(label: "MPSound.audio", qos: .userInitiated)
    private static var interruptionObserver: Task<Void, Never>?
    private static var loop: Cue?
    private static var fade: Task<Void, Never>?
    private static var backgroundObserver: Task<Void, Never>?
    private static var loopGuard: Task<Void, Never>?

    /// Hazırlanmakta olan döngü de sayılır: dosya açılınca kendiliğinden başlar.
    static var isLooping: Bool { loop != nil || pendingLoop != nil }

    /// Saf karar: test edilir.
    nonisolated static func shouldPlay(enabled: Bool, bedtime: Bool, speaking: Bool) -> Bool {
        enabled && !bedtime && !speaking
    }

    static func play(_ requested: Cue) {
        guard isAllowed else { return }
        var cue = requested
        if cue == .page {
            cue = pageCue(turn: pageTurns)
            pageTurns += 1
        }
        prepareSession()
        guard let player = players[cue] else {
            // Henüz hazır değil: dosya arka planda açılır, hazır olunca çalar.
            // Ana iş parçacığında çözülmez (Time Profiler, 16 Aralık 2026).
            pendingPlay.insert(cue)
            warmUp([cue])
            return
        }
        onAudio(player) { $0.currentTime = 0; $0.play() }
    }

    /// Çalma, durdurma ve başa sarma ses kuyruğunda yapılır (16 Aralık 2026,
    /// Time Profiler): `play()` ve `currentTime` ses kuyruğunu eşzamanlı
    /// kurup sıfırlıyor, sayfa çevirme karesinde ana iş parçacığını 20-60 ms
    /// tutuyordu. Tek seri kuyruk sırayı korur.
    private static func onAudio(_ player: AVAudioPlayer, _ work: @escaping (AVAudioPlayer) -> Void) {
        nonisolated(unsafe) let player = player
        audioQueue.async { work(player) }
    }

    /// Sesleri arka planda hazırlar; ekran açılırken çağrılır ki ilk dokunuşta
    /// dosya çözülmesin. Oturumu da önceden kurar.
    static func warmUp(_ cues: [Cue] = Cue.allCases) {
        prepareSession()
        _ = MPSpeech.shared  // ilk erişim pahalı: sayfa çevrilirken değil, şimdi.
        let wanted = cues.filter { players[$0] == nil && !loading.contains($0) }
        guard !wanted.isEmpty else { return }
        loading.formUnion(wanted)
        let jobs = wanted.map { (cue: $0, url: fileURL(for: $0), pan: $0.pan) }
        Task.detached(priority: .userInitiated) {
            for job in jobs {
                let player = job.url.flatMap { try? AVAudioPlayer(contentsOf: $0) }
                player?.pan = job.pan
                player?.prepareToPlay()
                await MainActor.run { MPSound.didLoad(job.cue, player) }
            }
        }
    }

    private static func didLoad(_ cue: Cue, _ player: AVAudioPlayer?) {
        loading.remove(cue)
        guard let player else { pendingPlay.remove(cue); if pendingLoop == cue { pendingLoop = nil }; return }
        players[cue] = player
        if pendingLoop == cue {
            pendingLoop = nil
            if isAllowed, loop == nil { beginLoop(cue, player) }
        }
        if pendingPlay.remove(cue) != nil, isAllowed {
            onAudio(player) { $0.currentTime = 0; $0.play() }
        }
    }

    static func startLoop(_ cue: Cue) {
        guard isAllowed, loop != cue || fade != nil else { return }
        stopLoop()
        prepareSession()
        observeBackground()
        guard let player = players[cue] else {
            pendingLoop = cue
            warmUp([cue])
            return
        }
        beginLoop(cue, player)
    }

    /// Müzik: kullanıcının kendi şarkısı ya da podcast'i çalıyorsa üstüne binmez.
    static func startMusic(_ cue: Cue) {
        guard !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint else { return }
        startLoop(cue)
    }

    private static func beginLoop(_ cue: Cue, _ player: AVAudioPlayer) {
        onAudio(player) {
            $0.numberOfLoops = -1
            $0.volume = 1
            $0.currentTime = 0
            $0.play()
        }
        loop = cue
        loopGuard = Task {
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                if !isAllowed { stopLoop(); return }
            }
        }
    }

    private static func observeBackground() {
        guard backgroundObserver == nil else { return }
        backgroundObserver = Task {
            for await _ in NotificationCenter.default.notifications(named: UIApplication.didEnterBackgroundNotification) {
                stopLoop()
            }
        }
    }

    static func stopLoop(fadeOut: TimeInterval = 0) {
        pendingLoop = nil
        fade?.cancel()
        fade = nil
        guard let cue = loop, let player = players[cue] else { return }
        if fadeOut > 0 {
            onAudio(player) { $0.setVolume(0, fadeDuration: fadeOut) }
            fade = Task {
                do { try await Task.sleep(for: .seconds(fadeOut)) } catch { return }
                stopLoop()
            }
        } else {
            loopGuard?.cancel()
            loopGuard = nil
            onAudio(player) {
                $0.stop()
                $0.numberOfLoops = 0
                $0.volume = 1
            }
            loop = nil
        }
    }

    static func stopAll() {
        stopLoop()
        players.values.forEach { onAudio($0) { $0.stop() } }
    }

    private static var isAllowed: Bool {
        let settings = MPSettingsStore.shared
        return shouldPlay(enabled: settings.sounds, bedtime: MPBedtime.isBedtime(settings: settings),
                          speaking: MPSpeech.shared.isSpeaking)
    }

    /// Yalnız ses oturumu; intro filmi sesleri açmadan önce bunu kurar.
    static func prepareSession() {
        guard !sessionReady else { return }
        sessionReady = true
        audioQueue.async {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try? AVAudioSession.sharedInstance().setActive(true)
        }
        // Kesinti (arama, Siri) oturumu kapatabilir: bitince yeniden kurulur.
        guard interruptionObserver == nil else { return }
        interruptionObserver = Task {
            for await _ in NotificationCenter.default.notifications(named: AVAudioSession.interruptionNotification) {
                sessionReady = false
            }
        }
    }

    static func fileURL(for cue: Cue) -> URL? {
        Bundle.main.url(forResource: cue.rawValue, withExtension: cue.fileExtension)
    }
}
