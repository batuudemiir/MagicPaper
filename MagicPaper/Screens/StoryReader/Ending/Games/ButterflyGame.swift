import Foundation

/// Kelebeğin kanadı: çocuk kanatlara boya koyar, kâğıt katlanınca boya öbür yana da çıkar.
/// Yanlışı yok; ne zaman uçacağına çocuk karar verir.
struct ButterflyGame: Equatable {
    struct Stroke: Equatable {
        let paint: Int
        /// Kelebeğin ortasına göre, birimle.
        var points: [CGPoint]
        /// Öbür yana da çıktı.
        var isPrinted = false
    }

    static let paints = 4
    /// Çizginin iki noktası arasında en az bu kadar yol olur.
    static let step = 4.0

    private(set) var strokes: [Stroke] = []
    var paint = 0
    private(set) var isFlying = false
    private var isDrawing = false

    /// Katlanmamış boya var.
    var hasFreshPaint: Bool { strokes.contains { !$0.isPrinted } }
    var canFly: Bool { !strokes.isEmpty && !hasFreshPaint && !isFlying }

    /// Parmak kanatta: ilk değişte benek, sürünce çizgi.
    mutating func draw(at point: CGPoint) {
        guard !isFlying else { return }
        guard isDrawing, var last = strokes.last else {
            isDrawing = true
            strokes.append(Stroke(paint: paint, points: [point]))
            return
        }
        let end = last.points[last.points.count - 1]
        guard hypot(point.x - end.x, point.y - end.y) >= Self.step else { return }
        last.points.append(point)
        strokes[strokes.count - 1] = last
    }

    mutating func lift() { isDrawing = false }

    /// Ekran okuyucuda: sıradaki boş yere benek.
    mutating func dab(_ paint: Int) {
        lift()
        self.paint = paint
        let spots = [CGPoint(x: -62, y: -70), CGPoint(x: -52, y: 38), CGPoint(x: -84, y: -96), CGPoint(x: -34, y: -40), CGPoint(x: -74, y: 58)]
        draw(at: spots[strokes.count % spots.count])
        lift()
    }

    /// Kanatlar birbirine basar: yeni boyaların aynası öbür yanda, eski boyanın altında kalır.
    mutating func fold() {
        guard hasFreshPaint, !isFlying else { return }
        lift()
        let mirrored = strokes.filter { !$0.isPrinted }.map { stroke in
            Stroke(paint: stroke.paint, points: stroke.points.map { CGPoint(x: -$0.x, y: $0.y) }, isPrinted: true)
        }
        for i in strokes.indices { strokes[i].isPrinted = true }
        strokes.insert(contentsOf: mirrored, at: 0)
    }

    mutating func fly() {
        if canFly { isFlying = true }
    }
}
