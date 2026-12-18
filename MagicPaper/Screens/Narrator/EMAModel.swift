import Foundation
import OSLog
#if canImport(OnnxRuntimeBindings)
import OnnxRuntimeBindings
#elseif canImport(onnxruntime_objc)
import onnxruntime_objc
#endif

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.magicpaper.kids", category: "EMAModel")

/// EMA Lightning (17 Aralık 2026, Batuhan): cihazda çalışan Türkçe anlatıcı.
///
/// Üç ONNX grafiği sırayla çalışır: `ema-text` (harfler → gizli durum + harf
/// süresi), `ema-sound` (kare planı + gürültü → gizli kareler), `ema-decoder`
/// (kareler → 48 kHz ses). Metin hiçbir yere gönderilmez. Model ve kod Apache-2.0
/// (canberkkkkkk/ema-lightning, ozcancelik/ema-lightning-onnx);
/// `Tools/ema-tts/LICENSES.md`. Ayrıntılar: `Tools/ema-tts/EMA_ONNX_SPEC.md`.
final class EMAModel: @unchecked Sendable {
    static let sampleRate: Double = 48_000
    static let hop = 1920
    static let latentDim = 64
    static let flowSteps = 4
    static let firstWindow = 25
    static let window = 100
    static let context = 8

    struct Output {
        var samples: [Float]
        /// Parçalardaki her kelimenin başladığı örnek (bu çıktının başından).
        var wordStartSamples: [Int]
    }

    enum Failure: Error { case unavailable, missingModel(String), badOutput(String) }

    /// Modeller pakette ve ONNX Runtime bağlıysa true.
    static var isBundled: Bool {
        #if canImport(OnnxRuntimeBindings) || canImport(onnxruntime_objc)
        ["ema-text", "ema-sound", "ema-decoder"].allSatisfy {
            Bundle.main.url(forResource: $0, withExtension: "onnx") != nil
        }
        #else
        false
        #endif
    }

    private static let lock = NSLock()
    private static var loaded: EMAModel?

    /// İlk çağrıda üç grafiği yükler (yaklaşık bir saniye); arka planda çağrılır.
    static func shared() throws -> EMAModel {
        lock.lock(); defer { lock.unlock() }
        if let loaded { return loaded }
        let model = try EMAModel()
        loaded = model
        return model
    }

    #if canImport(OnnxRuntimeBindings) || canImport(onnxruntime_objc)
    private let env: ORTEnv
    private let text: ORTSession
    private let sound: ORTSession
    private let decoder: ORTSession

    private init() throws {
        let start = Date()
        // Yerel kopya: iç fonksiyon `self.env`'i yakalarsa init bitmeden self kullanılmış olur.
        let env = try ORTEnv(loggingLevel: .warning)
        self.env = env
        let options = try ORTSessionOptions()
        try options.setGraphOptimizationLevel(.all)
        try options.setIntraOpNumThreads(2)
        func session(_ name: String) throws -> ORTSession {
            guard let url = Bundle.main.url(forResource: name, withExtension: "onnx") else {
                throw Failure.missingModel(name)
            }
            return try ORTSession(env: env, modelPath: url.path, sessionOptions: options)
        }
        text = try session("ema-text")
        sound = try session("ema-sound")
        decoder = try session("ema-decoder")
        logger.info("EMA yüklendi: \(Date().timeIntervalSince(start), format: .fixed(precision: 2)) sn")
    }

    /// Bir metni (bir cümle) seslendirir. `seed` aynıysa ses aynı çıkar.
    func synthesize(_ text: String, speed: Float, seed: Int64, fastStart: Bool) throws -> Output {
        var samples: [Float] = []
        var wordStarts: [Int] = []
        let pieces = EMAFrontend.chunk(EMAFrontend.normalize(text), speed: speed)
        for (k, piece) in pieces.enumerated() {
            try Task.checkCancellation()
            let offset = samples.count
            let ids = EMAFrontend.ids(for: piece.text)
            let (cw, wstart) = EMAFrontend.words(piece.text)
            let count = ids.count

            let textOut = try self.text.run(
                withInputs: ["ids": tensor(ids, shape: [1, count])],
                outputNames: ["h", "dur"], runOptions: nil)
            guard let h = textOut["h"], let durValue = textOut["dur"] else { throw Failure.badOutput("text") }
            let dur: [Float] = try floats(durValue)
            guard dur.count == count else { throw Failure.badOutput("dur") }

            let plan = EMAFrontend.plan(cw: cw, wstart: wstart, dur: dur, speed: speed)
            let frames = plan.frames
            guard frames > 0 else { continue }
            let noise = EMAFrontend.gaussian(seed: seed &* 1_000_003 &+ Int64(k),
                                             count: Self.flowSteps * frames * Self.latentDim)
            try Task.checkCancellation()
            let soundOut = try sound.run(
                withInputs: [
                    "h": h,
                    "cg": tensor(plan.cg, shape: [1, count]),
                    "fg": tensor(plan.fg, shape: [1, frames]),
                    "cw": tensor(cw, shape: [1, count]),
                    "fw": tensor(plan.fw, shape: [1, frames]),
                    "noise": tensor(noise, shape: [1, Self.flowSteps, frames, Self.latentDim]),
                ],
                outputNames: ["latents"], runOptions: nil)
            guard let latentValue = soundOut["latents"] else { throw Failure.badOutput("sound") }
            let latents: [Float] = try floats(latentValue)   // [T, 64]
            guard latents.count == frames * Self.latentDim else { throw Failure.badOutput("latents") }

            var s = 0
            while s < frames {
                try Task.checkCancellation()
                let e = min(frames, s + (s == 0 && k == 0 && fastStart ? Self.firstWindow : Self.window))
                let a = max(0, s - Self.context), b = min(frames, e + Self.context)
                let n = b - a
                // [n, 64] → [64, n] (kanallar önce)
                var z = [Float](repeating: 0, count: Self.latentDim * n)
                for f in 0..<n {
                    let row = (a + f) * Self.latentDim
                    for c in 0..<Self.latentDim { z[c * n + f] = latents[row + c] }
                }
                let decoded = try decoder.run(withInputs: ["z": tensor(z, shape: [1, Self.latentDim, n])],
                                              outputNames: ["audio"], runOptions: nil)
                guard let audioValue = decoded["audio"] else { throw Failure.badOutput("decoder") }
                let audio: [Float] = try floats(audioValue)
                let lo = (s - a) * Self.hop, hi = (e - a) * Self.hop
                guard hi <= audio.count else { throw Failure.badOutput("audio") }
                samples.append(contentsOf: audio[lo..<hi])
                s = e
            }
            wordStarts += plan.wordStartFrames.map { offset + $0 * Self.hop }
            if piece.pause > 0 {
                samples.append(contentsOf: [Float](repeating: 0, count: Int((piece.pause * Self.sampleRate).rounded())))
            }
        }
        return Output(samples: samples, wordStartSamples: wordStarts)
    }

    private func tensor<T>(_ values: [T], shape: [Int]) throws -> ORTValue {
        let data = values.withUnsafeBufferPointer { NSMutableData(bytes: $0.baseAddress, length: $0.count * MemoryLayout<T>.stride) }
        let type: ORTTensorElementDataType = T.self == Int64.self ? .int64 : .float
        return try ORTValue(tensorData: data, elementType: type, shape: shape.map { NSNumber(value: $0) })
    }

    private func floats(_ value: ORTValue) throws -> [Float] {
        let data = try value.tensorData() as Data
        return data.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
    }
    #else
    private init() throws { throw Failure.unavailable }
    func synthesize(_ text: String, speed: Float, seed: Int64, fastStart: Bool) throws -> Output {
        throw Failure.unavailable
    }
    #endif
}
