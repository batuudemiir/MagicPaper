import Foundation

/// Yol işareti: iki tahta kütükteki yuvalarına konur, ters gelen ok çevrilir.
/// Kural burada, çizim `SignGameStage`'te. Ölçü birimi masal sonununki: ekran 282 geniş.
struct SignGame: Equatable {
    enum Part: CaseIterable { case line, arrow }

    /// Tepsideki sıra; tekrar okumada yer değiştirir.
    let trayOrder: [Part]
    private(set) var placed: Set<Part> = []
    private(set) var arrowFacesRight = false

    init(seed: Int) { trayOrder = seed.isMultiple(of: 2) ? [.line, .arrow] : [.arrow, .line] }

    var isDone: Bool { placed.count == Part.allCases.count && arrowFacesRight }

    /// Çocuğun sıradaki işi: takılı kalana gösterilir. Ok ancak yuvasındayken çevrilir.
    var next: Part { placed.contains(.line) ? .arrow : .line }

    static func slot(_ part: Part) -> CGPoint { CGPoint(x: part == .line ? 93 : 188, y: 360) }

    /// Yuvaya bu kadar yakın bırakılan parça oturur.
    static let reach: Double = 46

    /// Bırakılan parça kendi yuvasına oturduysa `true`; oturmadıysa tepsiye döner.
    mutating func drop(_ part: Part, x: Double, y: Double) -> Bool {
        guard !placed.contains(part) else { return false }
        func far(_ other: Part) -> Double { hypot(x - Self.slot(other).x, y - Self.slot(other).y) }
        guard far(part) < Self.reach, far(part) < far(part == .line ? .arrow : .line) else { return false }
        placed.insert(part)
        return true
    }

    /// Tepsideki parçayı yerine koyar, yuvasındaki oku çevirir.
    mutating func tap(_ part: Part) {
        guard !isDone else { return }
        if placed.insert(part).inserted { return }
        if part == .arrow { arrowFacesRight.toggle() }
    }

    mutating func help() { tap(next) }
}
