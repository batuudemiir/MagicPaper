import AVFoundation
import Foundation
import OSLog

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.magicpaper.kids", category: "EMANarrator")

/// Masal anlatıcısının sesi (17 Aralık 2026, Batuhan): EMA Lightning sayfayı
/// cümle cümle, cihazda seslendirir; ilk cümle hazır olunca çalmaya başlar,
/// sonrakiler o çalarken yazılır. Cümle arası 0,5 sn, satır arası 0,8 sn sessizlik.
///
/// `MPSpeech` bunu kayıtsız Türkçe sayfalarda cihazın sesinin yerine kullanır;
/// sözleşme aynı: konum (kelime vurgusu), bitti, iptal.
@MainActor
final class EMANarrator {
    static let shared = EMANarrator()

    /// Bir okuma. `MPSpeech` kimliğini geç gelen haberleri ayırmak için kullanır.
    final class Utterance: Sendable {
        let text: String
        init(text: String) { self.text = text }
    }

    /// Anlatıcının hızı (Batuhan: 0,8). Ayardaki "Okuma hızı" bunu kaydırır.
    static func speed(for rate: MPSpeechRate) -> Float {
        switch rate {
        case .slow: return 0.7
        case .normal: return 0.8
        case .fast: return 0.9
        }
    }

    var onPosition: ((Utterance, NSRange) -> Void)?
    var onFinished: ((Utterance) -> Void)?
    /// Hiç ses çıkmadan başarısız olursa: `MPSpeech` cihazın sesine döner.
    var onFailed: ((Utterance) -> Void)?

    /// İlk cümlede kurulur: kurmak ana iş parçacığını saniyelerce bekletebiliyor ve
    /// `stop()` bir şey okunmamışken de çağrılıyor (23 Aralık 2026, ölçüldü).
    private lazy var engine = AVAudioEngine()
    private lazy var node = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: EMAModel.sampleRate, channels: 1)!
    private var configured = false

    private var current: Utterance?
    private var work: Task<Void, Never>?
    private var ticker: Timer?
    /// Sıraya giren sesin sonu (örnek). Çalma bu noktayı geçtiyse yeni cümle hemen başlar.
    private var scheduledEnd: Int64 = 0
    /// (başlangıç örneği, sayfa aralığı) sırayla.
    private var timeline: [(start: Int64, range: NSRange)] = []
    private var lastRange: NSRange?
    private var paused = false

    /// Ses sisteminin ilk açılışı, arka planda bir kez: `enqueue` beklemesin.
    nonisolated private static let warmAudio: Void = {
        _ = AVAudioEngine()
        _ = AVAudioPlayerNode()
    }()

    private init() {}

    /// Modeli arka planda yükler; okuyucu açılırken çağrılır ki ilk sayfa beklemesin.
    nonisolated static func prewarm() {
        guard EMAModel.isBundled else { return }
        Task.detached(priority: .utility) { _ = try? EMAModel.shared() }
    }

    @discardableResult
    func speak(_ text: String, rate: MPSpeechRate) -> Utterance {
        stop()
        let utterance = Utterance(text: text)
        current = utterance
        let sentences = EMAFrontend.sentences(in: text)
        let speed = Self.speed(for: rate)
        let format = format

        work = Task.detached(priority: .userInitiated) { [weak self] in
            var started = false
            do {
                _ = Self.warmAudio
                let model = try EMAModel.shared()
                for (index, sentence) in sentences.enumerated() {
                    try Task.checkCancellation()
                    let output = try model.synthesize(sentence.text, speed: speed,
                                                      seed: Int64(index), fastStart: index == 0)
                    let pause = Int((sentence.pauseAfter * EMAModel.sampleRate).rounded())
                    guard let buffer = Self.buffer(output.samples, trailingSilence: pause, format: format) else { continue }
                    // Kelime sayıları tutmazsa (sayılar, işaretler) bu cümlede vurgu yok.
                    let marks: [(Int, NSRange)] = output.wordStartSamples.count == sentence.wordRanges.count
                        ? Array(zip(output.wordStartSamples, sentence.wordRanges))
                        : []
                    let isLast = index == sentences.count - 1
                    await MainActor.run {
                        self?.enqueue(buffer, marks: marks, sentence: sentence.range,
                                      isLast: isLast, for: utterance)
                    }
                    started = true
                }
                if sentences.isEmpty {
                    await MainActor.run { self?.finish(utterance) }
                }
            } catch is CancellationError {
                return
            } catch {
                logger.error("EMA okuyamadı: \(String(describing: error), privacy: .public)")
                await MainActor.run {
                    guard let self, self.current === utterance else { return }
                    if started {
                        self.finish(utterance)
                    } else {
                        self.reset()
                        self.onFailed?(utterance)
                    }
                }
            }
        }
        return utterance
    }

    func pause() {
        guard current != nil, !paused else { return }
        if configured { node.pause() }
        paused = true
    }

    func resume() {
        guard current != nil, paused else { return }
        paused = false
        // Henüz ses gelmediyse ilk cümle `enqueue`'da kendisi başlar.
        guard configured else { return }
        if !engine.isRunning { try? engine.start() }
        node.play()
    }

    func stop() {
        work?.cancel()
        work = nil
        reset()
    }

    // MARK: - Sıra

    private func reset() {
        current = nil
        ticker?.invalidate()
        ticker = nil
        if configured {
            node.stop()
            if engine.isRunning { engine.stop() }
        }
        scheduledEnd = 0
        timeline = []
        lastRange = nil
        paused = false
    }

    private func configureIfNeeded() {
        guard !configured else { return }
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        configured = true
    }

    private func enqueue(_ buffer: AVAudioPCMBuffer, marks: [(Int, NSRange)], sentence: NSRange,
                         isLast: Bool, for utterance: Utterance) {
        guard current === utterance else { return }
        configureIfNeeded()
        if !engine.isRunning {
            do { try engine.start() } catch {
                logger.error("Ses motoru açılamadı: \(error.localizedDescription, privacy: .public)")
                reset()
                onFailed?(utterance)
                return
            }
        }
        // Çalma sıradaki sesi geçtiyse (yazım yetişmediyse) cümle şimdi başlar.
        let start = max(scheduledEnd, playedSamples() ?? 0)
        if marks.isEmpty {
            timeline.append((start, sentence))
        } else {
            for (offset, range) in marks { timeline.append((start + Int64(offset), range)) }
        }
        scheduledEnd = start + Int64(buffer.frameLength)

        node.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { [weak self] _ in
            guard isLast else { return }
            Task { @MainActor in self?.finish(utterance) }
        }
        if !node.isPlaying && !paused {
            node.play()
            startTicker()
        }
    }

    private func finish(_ utterance: Utterance) {
        guard current === utterance else { return }
        work = nil
        reset()
        onFinished?(utterance)
    }

    private func playedSamples() -> Int64? {
        guard node.isPlaying, let nodeTime = node.lastRenderTime,
              let playerTime = node.playerTime(forNodeTime: nodeTime) else { return nil }
        return playerTime.sampleTime
    }

    private func startTicker() {
        ticker?.invalidate()
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    private func tick() {
        guard let utterance = current, !paused, let now = playedSamples() else { return }
        guard let mark = timeline.last(where: { $0.start <= now }) else { return }
        if mark.range != lastRange {
            lastRange = mark.range
            onPosition?(utterance, mark.range)
        }
    }

    nonisolated private static func buffer(_ samples: [Float], trailingSilence: Int,
                                           format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let total = samples.count + trailingSilence
        guard total > 0, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(total)),
              let channel = buffer.floatChannelData?[0] else { return nil }
        for i in 0..<samples.count { channel[i] = max(-1, min(1, samples[i])) }
        for i in samples.count..<total { channel[i] = 0 }
        buffer.frameLength = AVAudioFrameCount(total)
        return buffer
    }
}
