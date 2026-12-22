import XCTest
@testable import MagicPaper

/// Hareket seti (23 Aralık 2026, `docs/HAREKET_SETI.md`): saf hareket modelleri.
final class MotionSetTests: XCTestCase {

    private let reactions: [RagiAct] = [.leap, .flip, .tickle, .nudge]

    // MARK: - Ragi

    func testReactionsEndCalm() {
        for act in reactions {
            let end = RagiMotion.duration(act)
            XCTAssertGreaterThan(end, 0, "\(act)")
            XCTAssertLessThanOrEqual(end, 2.5, "\(act) günlük sınırı aşar")
            let f = RagiMotion.frame(act: act, t: end + 0.01, seed: 0.2)
            XCTAssertEqual(f.hop, 0, accuracy: 0.001)
            XCTAssertEqual(f.sway, 0, accuracy: 0.001)
            XCTAssertEqual(f.squash, 0, accuracy: 0.01)
            XCTAssertEqual(f.ear, 0, accuracy: 0.02)
        }
    }

    /// Kemikler bundan fazla dönerse çizim birleşim yerinden kayar.
    func testBonesStayInsideTheDrawing() {
        for act in RagiAct.allCases {
            for t in stride(from: 0.0, to: 4, by: 0.01) {
                let f = RagiMotion.frame(act: act, t: t, seed: 0.5)
                XCTAssertLessThan(abs(f.ear), 0.22, "\(act) \(t)")
                XCTAssertLessThan(abs(f.tail), 0.36, "\(act) \(t)")
                XCTAssertLessThan(abs(f.arm), 0.26, "\(act) \(t)")
                XCTAssertLessThan(abs(f.head), 0.12, "\(act) \(t)")
                XCTAssertLessThan(abs(f.squash), 0.26, "\(act) \(t)")
                XCTAssertGreaterThanOrEqual(f.hop, 0, "\(act) \(t)")
            }
        }
    }

    func testFollowThroughComesAfterLanding() throws {
        let landing = try XCTUnwrap(RagiMotion.jumps(.leap).first).landing
        let peak = stride(from: landing, to: landing + 0.3, by: 0.01)
            .map { abs(RagiMotion.frame(act: .leap, t: $0, seed: 0).ear) }.max() ?? 0
        XCTAssertGreaterThan(peak, 0.08)
    }

    func testFlipLandsUpright() throws {
        let jump = try XCTUnwrap(RagiMotion.jumps(.flip).first)
        XCTAssertEqual(RagiMotion.frame(act: .flip, t: jump.landing, seed: 0).spin, 2 * .pi, accuracy: 0.001)
        XCTAssertEqual(RagiMotion.frame(act: .flip, t: jump.start, seed: 0).spin, 0, accuracy: 0.001)
    }

    /// Uyuyan Ragi uyanmaz: zıplamaz, göz açıp kapamaz.
    func testSleepingRagiNeverWakes() {
        XCTAssertEqual(Mascot.sleeping.touchReactions, [.nudge])
        for t in stride(from: 0.0, to: 3, by: 0.02) {
            let f = RagiMotion.frame(act: .nudge, t: t, seed: 0.4)
            XCTAssertEqual(f.hop, 0)
            XCTAssertEqual(f.blink, 0)
        }
    }

    func testEveryAwakePoseHasEars() {
        for mascot in Mascot.allCases where mascot.defaultAct != .sleep {
            XCTAssertNotNil(RagiRig.of(mascot).earLeft, "\(mascot)")
            XCTAssertNotNil(RagiRig.of(mascot).earRight, "\(mascot)")
        }
    }

    // MARK: - Mühür

    func testSealOrder() {
        let b = MP.M.SealBeat.self
        XCTAssertLessThanOrEqual(b.total, 2.5)
        // Vuruştan önce renk yayılmaz, Ragi ve yazı görünmez.
        let before = SealMotion.frame(at: b.hit - 0.01)
        XCTAssertEqual(before.wipe, 0)
        XCTAssertFalse(before.ragiShown)
        XCTAssertEqual(before.titleTime, 0)
        // Donma: vuruş karesi tutulur.
        XCTAssertEqual(SealMotion.frame(at: b.hit + 0.01).sealY, SealMotion.frame(at: b.hit + b.hold).sealY)
        XCTAssertLessThan(SealMotion.frame(at: b.hit).sealY, 0.85)
        // Yazı, zemin bütünüyle rozetin rengi olmadan okunmaz.
        XCTAssertGreaterThan(SealMotion.frame(at: b.detail).wipe, 0.99)
        XCTAssertEqual(SealMotion.frame(at: b.total), .settled)
    }

    // MARK: - Kâğıt

    func testPaperFollowsTheMode() {
        XCTAssertEqual(PaperKind(mode: .adventure), .adventure)
        XCTAssertEqual(PaperKind(mode: .learning), .learning)
        XCTAssertEqual(PaperKind(mode: .bedtime), .bedtime)
        XCTAssertEqual(PaperKind(mode: nil), .plain)
        XCTAssertTrue(PaperKind.adventure.shapes.contains(.leaf))
        XCTAssertTrue(PaperKind.bedtime.shapes.contains(.moon))
    }

    /// Kâğıt önce yükselir, sonra havada yavaşça iner; taş gibi düşmez.
    func testPaperRisesThenDrifts() {
        let piece = PaperPiece(angle: -.pi / 2, speed: 600, spin: 0, flutter: 4, phase: 0,
                               size: 12, shape: .scrap, tone: .lav)
        XCTAssertLessThan(piece.position(0.4).y, -100)
        let late = piece.position(2.0).y - piece.position(1.5).y
        XCTAssertGreaterThan(late, 0)
        XCTAssertLessThan(late, PaperPiece.fall * 0.6)
    }
}
