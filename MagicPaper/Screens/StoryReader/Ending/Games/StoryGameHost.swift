import SwiftUI
import UIKit

/// Oyunun ortak durumu: söz, bekleyen çocuğa yardım, bitiş.
@MainActor
final class StoryGameHost: ObservableObject {
    @Published private(set) var line: MPVoiceLine?
    @Published private(set) var nudge = StoryGameNudge.none
    @Published private(set) var isDone = false
    /// Artınca kahraman kendi hareketini oynar.
    @Published var cheer = 0

    /// Sıradaki iş kendiliğinden olabilir mi: Damla, Kelebek ve Kâğıt sahnede olamaz.
    var helps = true
    var speaks = true
    var locale = Locale(identifier: "tr_TR")
    /// Oyun kapandı: bekleyen hiçbir iş ses, söz ya da titreşim vermez.
    private(set) var isClosed = false
    private var lastTouch = Date()

    func say(_ next: MPVoiceLine, again: Bool = false) {
        guard !isClosed, again || line != next else { return }
        line = next
        if UIAccessibility.isVoiceOverRunning {
            UIAccessibility.post(notification: .announcement, argument: MPAppLanguage.interfaceText(next.text, locale: locale))
        } else if speaks, !isBedtime, MPSettingsStore.shared.sounds {
            MPSpeech.shared.speak(next)
        }
    }

    /// Uyku saati oyunun ortasında geldi: söz ve titreşim kesilir (`MPSound` saate kendisi bakar).
    private var isBedtime: Bool { MPBedtime.isBedtime(settings: .shared) }

    /// Parça yerine oturdu.
    func settle(_ cue: MPSound.Cue) {
        guard !isClosed else { return }
        if !isBedtime { MPHaptics.selection() }
        MPSound.play(cue)
    }

    /// Çocuk bir şey yaptı: yardım baştan sayar.
    func touched() {
        lastTouch = Date()
        if nudge != .none { nudge = .none }
    }

    /// Oyun açıkken bekleyeni izler.
    func watch() async {
        touched()
        while !Task.isCancelled, !isDone {
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled, !isDone else { return }
            let next = StoryGameNudge.after(Date().timeIntervalSince(lastTouch), helps: helps)
            guard next != nudge else { continue }
            nudge = next
            if next == .say, let line { say(line, again: true) }
        }
    }

    func finish() {
        guard !isDone, !isClosed else { return }
        nudge = .none
        isDone = true
        cheer += 1
        if speaks, !isBedtime { MPHaptics.storyEnding() }
        if speaks { MPSound.play(.ending) }
    }

    /// `seconds` sonra, okunan söz bitince. Söz sözü kesmez; zil de söz sürerken duyulmaz.
    func after(_ seconds: Double, _ work: @escaping @MainActor () -> Void) {
        Task {
            try? await Task.sleep(for: .seconds(seconds))
            var waited = 0.0
            while speaks, MPSpeech.shared.isSpeaking, waited < 10, !isClosed {
                try? await Task.sleep(for: .milliseconds(100))
                waited += 0.1
            }
            guard !isClosed else { return }
            touched()
            work()
        }
    }

    /// Çocuk zile bastı: söz susar, zil duyulur.
    func hush() {
        if speaks { MPSpeech.shared.stop() }
    }

    func close() {
        isClosed = true
        if speaks { MPSpeech.shared.stop() }
    }
}

/// Oyun sahnesinin ölçüsü: örneğin 282 x 582 birimlik karesi ekranın ortasında durur.
struct StoryGameSpace: Equatable {
    /// Bundan kısa sürükleme dokunmadır.
    static let tapSlop: CGFloat = 10

    let size: CGSize
    let unit: CGFloat
    let origin: CGPoint

    init(size: CGSize, unit: CGFloat, origin: CGPoint) {
        self.size = size
        self.unit = unit
        self.origin = origin
    }

    init(size: CGSize) {
        self.size = size
        unit = max(0.1, min(size.width / 282, size.height / 582))
        origin = CGPoint(x: (size.width - 282 * unit) / 2, y: (size.height - 582 * unit) / 2)
    }

    func point(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: origin.x + CGFloat(x) * unit, y: origin.y + CGFloat(y) * unit)
    }

    /// Ekrandaki nokta, birimle.
    func units(_ point: CGPoint) -> CGPoint {
        CGPoint(x: (point.x - origin.x) / unit, y: (point.y - origin.y) / unit)
    }

    /// `x`'te tepenin yüzeyi; `hill` tepenin en üstü, birimle.
    func rim(_ x: Double, hill: Double) -> CGPoint {
        let top = point(0, hill).y, at = point(x, 0).x
        return CGPoint(x: at, y: HillGeometry(size: size).rimY(x: at, top: top))
    }

    func length(_ units: Double) -> CGFloat { CGFloat(units) * unit }
}

/// Oyunların paketteki çizimleri: arka planda küçültülür, kenar boşluğu kesilir.
enum StoryGameArt {
    static func url(_ name: String) -> URL? { Bundle.main.url(forResource: name, withExtension: "mpart") }

    /// `side`: en uzun kenar, piksel. `trims`: boş kenar kesilir; yeri kenarına göre
    /// ölçülmüş çizimlerde kapalı.
    static func load(_ names: [String], side: CGFloat = 700, trims: Bool = true) async -> [String: UIImage] {
        await Task.detached(priority: .userInitiated) {
            var art: [String: UIImage] = [:]
            for name in names {
                guard let url = url(name), let image = UIImage(contentsOfFile: url.path) else { continue }
                art[name] = trims ? trimmed(image, side: side) : (image.preparingForDisplay() ?? image)
            }
            return art
        }.value
    }

    /// Kâğıttan kesilmiş gibi: çizimin çevresinde beyaz kenar.
    static func cutOut(_ image: UIImage, edge: CGFloat) -> UIImage {
        let size = CGSize(width: image.size.width + edge * 2, height: image.size.height + edge * 2)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let paper = image.withTintColor(UIColor(MP.C.introPaper), renderingMode: .alwaysOriginal)
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            for i in 0..<20 {
                let angle = Double(i) * .pi / 10
                paper.draw(at: CGPoint(x: edge + edge * 0.85 * CGFloat(cos(angle)), y: edge + edge * 0.85 * CGFloat(sin(angle))))
            }
            image.draw(at: CGPoint(x: edge, y: edge))
        }
    }

    /// Çizimin tek renk gölgesi. Boyanarak çizilir: SwiftUI `withTintColor`ın rengini kendisi göstermez.
    static func silhouette(_ image: UIImage, color: UIColor) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = false
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
            image.withTintColor(color, renderingMode: .alwaysOriginal).draw(at: .zero)
        }
    }

    /// Çizimin yalnız dış çizgisi: içi boş, `edge` kalınlığında.
    static func outline(_ image: UIImage, edge: CGFloat, color: UIColor) -> UIImage {
        let size = CGSize(width: image.size.width + edge * 2, height: image.size.height + edge * 2)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let ink = image.withTintColor(color, renderingMode: .alwaysOriginal)
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            for i in 0..<28 {
                let angle = Double(i) * .pi / 14
                ink.draw(at: CGPoint(x: edge + edge * 0.7 * CGFloat(cos(angle)), y: edge + edge * 0.7 * CGFloat(sin(angle))))
            }
            image.draw(at: CGPoint(x: edge, y: edge), blendMode: .destinationOut, alpha: 1)
        }
    }

    /// Boş kenarı kesilmiş, küçültülmüş çizim.
    static func trimmed(_ image: UIImage, side: CGFloat) -> UIImage {
        guard let source = image.cgImage else { return image }
        // Dolu alan küçük bir kopyada aranır.
        let small = 160.0 / Double(max(source.width, source.height))
        let width = max(1, Int(Double(source.width) * small)), height = max(1, Int(Double(source.height) * small))
        var alpha = [UInt8](repeating: 0, count: width * height)
        alpha.withUnsafeMutableBytes { bytes in
            let context = CGContext(data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8,
                                    bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
                                    bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue)
            context?.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        var (left, right, top, bottom) = (width, -1, height, -1)
        for y in 0..<height {
            for x in 0..<width where alpha[y * width + x] > 8 {
                left = min(left, x); right = max(right, x)
                top = min(top, y); bottom = max(bottom, y)
            }
        }
        var box = CGRect(x: 0, y: 0, width: source.width, height: source.height)
        if right >= left, bottom >= top {
            box = CGRect(x: Double(left) / small, y: Double(top) / small,
                         width: Double(right - left + 1) / small, height: Double(bottom - top + 1) / small)
                .integral.intersection(box)
        }
        guard let cut = source.cropping(to: box) else { return image }
        let scale = min(1, side / max(box.width, box.height))
        let size = CGSize(width: max(1, box.width * scale), height: max(1, box.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            UIImage(cgImage: cut).draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
