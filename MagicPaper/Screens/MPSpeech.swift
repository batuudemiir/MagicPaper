import AVFoundation
import SwiftUI
import OSLog

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.magicpaper.kids", category: "MPSpeech")

/// Sesli okuma motoru.
/// Tasarım "Sesli okuma"yı hem ayar hem okuyucu kontrolü olarak tanımlıyordu
/// ama arkasında ses yoktu; bu tip gerçek seslendirmeyi sağlar.
///
/// FAZ 18: sayfanın ailenin sesiyle kaydı varsa (`recording`) o çalınır,
/// yoksa masal anlatıcısı okur. Okuyucu ve Uyku modu farkı bilmez: aynı
/// `isSpeaking`/`isPaused`/`onFinished` sözleşmesi.
/// Anlatıcının o an okuduğu yer (21 Ekim 2026): okunan metin ve kelimenin
/// UTF-16 konumu. Okuyucu sayfası cümle takibinde okur. Ayrı nesne, çünkü her
/// kelimede değişir; okuyucunun geri kalanı her kelimede yeniden çizilmesin.
/// Ailenin sesi çalarken `nil`: kayıtta kelime zamanı yok.
@MainActor
final class MPSpokenPosition: ObservableObject {
    static let shared = MPSpokenPosition()
    struct Spoken: Equatable {
        let text: String
        let location: Int
        /// Okunan kelimenin UTF-16 uzunluğu (3-6 yaşta kelime vurgusu).
        var length: Int = 0
    }
    @Published fileprivate(set) var value: Spoken?
    private init() {}
}

@MainActor
final class MPSpeech: NSObject, ObservableObject {
    static let shared = MPSpeech()

    @Published private(set) var isSpeaking = false
    @Published private(set) var isPaused = false
    @Published private(set) var voiceUnavailable = false

    /// Cihazın sesi, ilk kullanımda kurulur: kurmak pahalı ve Türkçe metni o okumuyor.
    private lazy var synthesizer: AVSpeechSynthesizer = {
        let synthesizer = AVSpeechSynthesizer()
        synthesizer.delegate = self
        return synthesizer
    }()
    /// Cihazın sesi bir kez olsun kullanıldı mı; kullanılmadıysa sorulmaz, kurulmaz.
    private var usedSynthesizer = false
    /// Oturumu biz açtık. Kapatmak ana iş parçacığını bekletir; açık değilse kapatılmaz.
    private var holdsSession = false
    /// Ailenin sesi çalarken.
    private var player: AVAudioPlayer?
    /// Şu an okunan metin. Bir okuma durdurulup yenisi başladığında eskisinin
    /// "iptal" ya da "bitti" haberi geç gelir; yeni okumanın durumunu ezmesin,
    /// `onFinished`'i yanlış sayfa için çağırmasın diye karşılaştırılır.
    private var current: ObjectIdentifier?

    /// Bir metin sonuna kadar okununca (durdurulunca değil). Okuyucu sesli
    /// okurken sonraki sayfaya geçer, Uyku modu sonraki sayfayı okur.
    var onFinished: (() -> Void)?

    /// Kayıtsız Türkçe sayfayı EMA anlatıcısı okuyor (17 Aralık 2026).
    private var narrating = false
    private let narrator = EMANarrator.shared

    private override init() {
        super.init()
        narrator.onPosition = { [weak self] utterance, range in
            guard let self, self.isCurrent(ObjectIdentifier(utterance)) else { return }
            MPSpokenPosition.shared.value = .init(text: utterance.text, location: range.location, length: range.length)
        }
        narrator.onFinished = { [weak self] utterance in
            guard let self, self.isCurrent(ObjectIdentifier(utterance)) else { return }
            self.narrating = false
            self.current = nil
            MPSpokenPosition.shared.value = nil
            self.isSpeaking = false
            self.isPaused = false
            self.deactivateSession()
            self.onFinished?()
        }
        narrator.onFailed = { [weak self] utterance in
            guard let self, self.isCurrent(ObjectIdentifier(utterance)) else { return }
            self.narrating = false
            self.current = nil
            self.speakWithSystemVoice(utterance.text, language: "tr-TR", pitch: 1.05)
        }
    }

    /// Sessize alma anahtarı açıkken de masal duyulsun diye oturum `playback`.
    private func activateSession() {
        holdsSession = true
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio,
                                                            options: [.duckOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            logger.error("Ses oturumu açılamadı: \(error.localizedDescription, privacy: .private)")
        }
    }

    private func deactivateSession() {
        guard holdsSession else { return }
        holdsSession = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func voice(for language: String) -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices()
        let exact = voices.filter { $0.language == language }
        if let best = exact.max(by: { $0.quality.rawValue < $1.quality.rawValue }) { return best }

        let code = Locale(identifier: language).language.languageCode
        if let systemVoice = AVSpeechSynthesisVoice(language: language),
           Locale(identifier: systemVoice.language).language.languageCode == code {
            return systemVoice
        }
        return voices.filter { Locale(identifier: $0.language).language.languageCode == code }
            .max(by: { $0.quality.rawValue < $1.quality.rawValue })
    }

    func speak(_ text: String, language: String = "tr-TR", recording: URL? = nil) {
        speak(text, language: language, recording: recording, pitch: 1.05)
    }

    /// - Parameter pitch: okul öncesi akışta arkadaşları ayırmak için perde
    ///   (26 Kasım 2026); anlatıcının perdesi 1.05.
    func speak(_ text: String, language: String = "tr-TR", recording: URL? = nil, pitch: Float) {
        if let recording, play(recording) { return }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // Türkçe metni cihazda EMA anlatıcısı okur (17 Aralık 2026, Batuhan:
        // cihazın sesi robot gibi). Model yoksa ya da açılamazsa cihazın sesi.
        if language.hasPrefix("tr"), EMAModel.isBundled {
            stop()
            activateSession()
            logger.info("Anlatıcı: EMA")
            let utterance = narrator.speak(trimmed, rate: MPSettingsStore.shared.speechRate)
            narrating = true
            current = ObjectIdentifier(utterance)
            isSpeaking = true
            isPaused = false
            return
        }
        speakWithSystemVoice(trimmed, language: language, pitch: pitch)
    }

    /// Cihazın anlatıcısı: Türkçe olmayan metin ya da EMA açılamadığında.
    private func speakWithSystemVoice(_ trimmed: String, language: String, pitch: Float) {
        logger.info("Anlatıcı: cihazın sesi (\(language, privacy: .public), EMA paketi: \(EMAModel.isBundled))")
        stop()
        guard let voice = voice(for: language) else {
            voiceUnavailable = true
            return
        }
        activateSession()

        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.voice = voice
        // Çocuğa okurken varsayılan hız fazla hızlı geliyor.
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * MPSettingsStore.shared.speechRate.multiplier
        utterance.pitchMultiplier = pitch
        utterance.postUtteranceDelay = 0.2

        current = ObjectIdentifier(utterance)
        usedSynthesizer = true
        synthesizer.speak(utterance)
        isSpeaking = true
        isPaused = false
    }

    /// Arayüzün sesli cümlesi: stüdyo kaydı pakette varsa o, yoksa cihazın
    /// sesi aynı cümleyi satırın perdesiyle okur (26 Kasım 2026).
    func speak(_ line: MPVoiceLine) {
        speak(line.text, recording: line.recording, pitch: line.pitch)
    }

    /// Ailenin sesiyle kaydedilmiş sayfa. Dosya açılmazsa anlatıcıya kalır.
    private func play(_ file: URL) -> Bool {
        logger.info("Anlatıcı: kayıtlı ses")
        stop()
        activateSession()
        guard let player = try? AVAudioPlayer(contentsOf: file) else { return false }
        player.delegate = self
        guard player.play() else { return false }
        self.player = player
        current = ObjectIdentifier(player)
        isSpeaking = true
        isPaused = false
        return true
    }

    func pause() {
        if narrating {
            guard isSpeaking, !isPaused else { return }
            narrator.pause()
            isPaused = true
            return
        }
        if let player, player.isPlaying {
            player.pause()
            isPaused = true
            return
        }
        guard usedSynthesizer, synthesizer.isSpeaking, !synthesizer.isPaused else { return }
        synthesizer.pauseSpeaking(at: .word)
        isPaused = true
    }

    func resume() {
        if narrating {
            guard isPaused else { return }
            narrator.resume()
            isPaused = false
            return
        }
        if let player, isPaused {
            player.play()
            isPaused = false
            return
        }
        guard usedSynthesizer, synthesizer.isPaused else { return }
        synthesizer.continueSpeaking()
        isPaused = false
    }

    /// Okunan bir şey yoksa hiçbir şey yapmaz: ekranlar kapanırken de çağırır
    /// ve boşa yayılan her değer onları yeniden çizer.
    func stop() {
        if voiceUnavailable { voiceUnavailable = false }
        if narrating {
            narrator.stop()
            narrating = false
        }
        player?.stop()
        player = nil
        if usedSynthesizer, synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
        current = nil
        if isSpeaking { isSpeaking = false }
        if isPaused { isPaused = false }
        if MPSpokenPosition.shared.value != nil { MPSpokenPosition.shared.value = nil }
        deactivateSession()
    }

    /// Bir delege haberi şu anki okumaya mı ait (geç gelen haber değil mi).
    func isCurrent(_ utterance: ObjectIdentifier) -> Bool { current == utterance }

    /// Okuyucudaki tek butonun davranışı: çalıyorsa duraklat, duraklamışsa
    /// devam et, duruyorsa baştan oku.
    func toggle(_ text: String, language: String = "tr-TR", recording: URL? = nil) {
        if isSpeaking && !isPaused {
            pause()
        } else if isPaused {
            resume()
        } else {
            speak(text, language: language, recording: recording)
        }
    }
}

extension MPSpeech: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let finished = ObjectIdentifier(player)
        Task { @MainActor in
            guard self.isCurrent(finished) else { return }
            self.current = nil
            MPSpokenPosition.shared.value = nil
            self.player = nil
            self.isSpeaking = false
            self.isPaused = false
            self.deactivateSession()
            self.onFinished?()
        }
    }
}

extension MPSpeech: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       didFinish utterance: AVSpeechUtterance) {
        let finished = ObjectIdentifier(utterance)
        Task { @MainActor in
            guard self.isCurrent(finished) else { return }
            self.current = nil
            MPSpokenPosition.shared.value = nil
            self.isSpeaking = false
            self.isPaused = false
            self.deactivateSession()
            self.onFinished?()
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       didCancel utterance: AVSpeechUtterance) {
        let cancelled = ObjectIdentifier(utterance)
        Task { @MainActor in
            guard self.isCurrent(cancelled) else { return }
            self.current = nil
            MPSpokenPosition.shared.value = nil
            self.isSpeaking = false
            self.isPaused = false
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       willSpeakRangeOfSpeechString characterRange: NSRange,
                                       utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        let text = utterance.speechString
        let location = characterRange.location
        let length = characterRange.length
        Task { @MainActor in
            guard self.isCurrent(id) else { return }
            MPSpokenPosition.shared.value = .init(text: text, location: location, length: length)
        }
    }
}
