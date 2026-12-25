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

    /// El sallarken yalnız kol oynar: sınır patiyi içine alır, yanağı ve kulağı almaz.
    func testWavingArmLeavesTheCheekAlone() throws {
        let rig = RagiRig.of(.waving)
        XCTAssertNil(rig.arm)
        let limb = try XCTUnwrap(rig.limb)
        let path = CGMutablePath()
        path.addLines(between: limb.edge)
        path.closeSubpath()
        for paw in [CGPoint(x: 0.9, y: 0.4), CGPoint(x: 0.86, y: 0.4), CGPoint(x: 0.82, y: 0.5)] {
            XCTAssertTrue(path.contains(paw), "\(paw)")
        }
        for face in [CGPoint(x: 0.84, y: 0.38), CGPoint(x: 0.87, y: 0.33), CGPoint(x: 0.78, y: 0.44), CGPoint(x: 0.72, y: 0.3)] {
            XCTAssertFalse(path.contains(face), "\(face)")
        }
        XCTAssertLessThan(limb.root, limb.full)
    }

    /// Sevinçte pati yanağın önünde: kalktığı yer yanağın kendi tüyüyle kapanır, yanak çekilmez.
    func testCheerArmsLeaveTheCheekAlone() throws {
        let rig = RagiRig.of(.cheer)
        let palms = [(try XCTUnwrap(rig.limb), CGPoint(x: 0.85, y: 0.41)),
                     (try XCTUnwrap(rig.limbLeft), CGPoint(x: 0.33, y: 0.46))]
        for (limb, palm) in palms {
            XCTAssertGreaterThanOrEqual(limb.cover.count, 3)
            XCTAssertLessThan(limb.share, 1)
            let cover = CGMutablePath()
            cover.addLines(between: limb.cover)
            cover.closeSubpath()
            XCTAssertTrue(cover.contains(palm), "\(palm)")
            // Dışarı ne kadar savrulursa savrulsun kapanan yer patinin arkasında kalır.
            let side: Double = limb.pivot.x > 0.5 ? 1 : -1
            XCTAssertEqual(abs(limb.turn(side * 0.4)), RagiRig.Limb.openLimit, accuracy: 0.001)
            XCTAssertEqual(limb.turn(-side * 0.1), -side * 0.1 * limb.share, accuracy: 1e-9)
        }
        let waving = try XCTUnwrap(RagiRig.of(.waving).limb)
        XCTAssertEqual(waving.turn(0.2), 0.2, accuracy: 1e-9)
        let right = try XCTUnwrap(rig.limb), edge = CGMutablePath()
        edge.addLines(between: right.edge)
        edge.closeSubpath()
        for cheek in [CGPoint(x: 0.74, y: 0.40), CGPoint(x: 0.70, y: 0.44), CGPoint(x: 0.76, y: 0.34)] {
            XCTAssertFalse(edge.contains(cheek), "\(cheek)")
        }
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

    // MARK: - Küçük anlar (2. aşama)

    private var moments: [(name: String, total: Double, pose: (Double) -> MPPose)] {
        [("damga", MP.M.StampBeat.total, MPMoment.stamp(at:)),
         ("zıplama", MP.M.HopBeat.total, MPMoment.hop(at:)),
         ("uzama", MP.M.StretchBeat.total, MPMoment.stretch(at:)),
         ("zil", MP.M.bellRing, MPMoment.bell(at:)),
         ("oturma", MP.M.cardSettle, MPMoment.settle(at:)),
         ("dönüş", MP.M.SpinBeat.total, MPMoment.spin(at:))]
    }

    /// Dinlenme duruşuyla başlar, ona döner; son karede sıçrama görünmez.
    func testMomentsStartAndEndAtRest() {
        for moment in moments {
            XCTAssertLessThanOrEqual(moment.total, 1.5, moment.name)
            XCTAssertEqual(moment.pose(0), .rest, moment.name)
            XCTAssertEqual(moment.pose(moment.total), .rest, moment.name)
            let last = moment.pose(moment.total - 0.001)
            XCTAssertEqual(last.scaleX, 1, accuracy: 0.01, moment.name)
            XCTAssertEqual(last.scaleY, 1, accuracy: 0.01, moment.name)
            XCTAssertEqual(last.lift, 0, accuracy: 0.2, moment.name)
            XCTAssertEqual(last.angle, 0, accuracy: 0.01, moment.name)
            // Tam tur dinlenmeyle aynı görünür.
            XCTAssertEqual(cos(last.spin), 1, accuracy: 0.001, moment.name)
        }
    }

    func testMomentsStaySmall() {
        for moment in moments {
            for t in stride(from: 0.0, to: moment.total, by: 0.01) {
                let p = moment.pose(t)
                XCTAssertLessThan(abs(p.scaleX - 1), 0.25, "\(moment.name) \(t)")
                XCTAssertLessThan(abs(p.scaleY - 1), 0.25, "\(moment.name) \(t)")
                XCTAssertLessThanOrEqual(p.lift, 0, "\(moment.name) \(t)")
                XCTAssertLessThan(abs(p.angle), 0.34, "\(moment.name) \(t)")
            }
        }
    }

    /// Eylem ve titreşim damganın en küçük olduğu anda gelir.
    func testStampHitsWhenTheActionFires() {
        let hit = MPMoment.stamp(at: MP.M.StampBeat.hit).scaleX
        for t in stride(from: 0.0, to: MP.M.StampBeat.total, by: 0.01) {
            XCTAssertGreaterThanOrEqual(MPMoment.stamp(at: t).scaleX, hit - 0.0001)
        }
    }

    func testArrivalsNeverKeepTheChildWaiting() {
        let b = MP.M.ArrivalBeat.self
        XCTAssertLessThan(b.delay(0), b.delay(1))
        XCTAssertEqual(b.delay(200), b.delay(b.lastStep))
        XCTAssertLessThan(b.delay(200), b.window)
    }

    func testDressingLandsBeforeTheHop() {
        let b = MP.M.DressBeat.self
        XCTAssertEqual(HeroDressMotion.frame(at: 0).fall, 1)
        XCTAssertGreaterThan(HeroDressMotion.frame(at: b.hit - 0.01).fall, 0)
        XCTAssertEqual(HeroDressMotion.frame(at: b.hit).fall, 0)
        XCTAssertEqual(HeroDressMotion.frame(at: b.hit).pose.lift, 0)
        XCTAssertLessThan(HeroDressMotion.frame(at: (b.jump + b.land) / 2).pose.lift, -10)
        XCTAssertEqual(HeroDressMotion.frame(at: b.total), HeroDressMotion.Frame())
    }

    @MainActor
    func testStillScreensDoNotWaitForTheStamp() {
        var acted = false
        var stamped = false
        XCTAssertNil(MPStampTap.run(still: true, stamp: { stamped = true }, action: { acted = true }))
        XCTAssertTrue(acted)
        XCTAssertFalse(stamped)
    }

    /// Vuruş beklenirken ikinci karo seçilemez; iki adım birden atlanmaz.
    @MainActor
    func testOnlyTheFirstTileCounts() async {
        var chosen: [Int] = []
        let first = MPStampTap.run(still: false, stamp: {}, action: { chosen.append(1) })
        let second = MPStampTap.run(still: false, stamp: {}, action: { chosen.append(2) })
        XCTAssertNil(second)
        await first?.value
        XCTAssertEqual(chosen, [1])
    }

    // MARK: - 4. aşama

    func testLeapAndDropStartAndEndAtRest() {
        for (pose, total) in [(MPMoment.leap(at:), MP.M.FaceBeat.total), (MPMoment.drop(at:), MP.M.DropBeat.total)] {
            XCTAssertEqual(pose(0), .rest)
            XCTAssertEqual(pose(total), .rest)
            XCTAssertLessThan(pose(0.15).lift, 0, "Havada yukarıda olmalı")
        }
    }

    func testPaintGoesLeftToRightAfterTheStarLands() {
        let hit = MP.M.PaintBeat.hit
        XCTAssertEqual(PaintMotion.paint(0, at: hit), 0)
        let middle = (MP.M.PaintBeat.pour + MP.M.PaintBeat.pourEnd) / 2
        XCTAssertGreaterThan(PaintMotion.paint(0, at: middle), PaintMotion.paint(2, at: middle))
        XCTAssertGreaterThan(PaintMotion.frame(at: middle).stream, 0.9)
        XCTAssertEqual(PaintMotion.frame(at: hit + 0.01).star, 0, "Yıldız kovanın içinde")
        for book in 0..<3 {
            XCTAssertEqual(PaintMotion.paint(book, at: MP.M.PaintBeat.total), 1)
            XCTAssertEqual(PaintMotion.book(book, at: MP.M.PaintBeat.total), .rest)
        }
        XCTAssertEqual(PaintMotion.frame(at: MP.M.PaintBeat.total), PaintFrame())
        XCTAssertEqual(PaintMotion.frame(at: 0), PaintFrame())
        XCTAssertLessThanOrEqual(MP.M.PaintBeat.total, 2.5)
    }

    func testLockFallsBeforeTheButtonComes() {
        XCTAssertEqual(LockMotion.frame(at: 0).button, 0)
        XCTAssertEqual(LockMotion.frame(at: 0).fall, 0)
        XCTAssertFalse(LockMotion.frame(at: 0).checkShown)
        XCTAssertEqual(LockMotion.frame(at: MP.M.LockBeat.fall).button, 0)
        XCTAssertEqual(LockMotion.frame(at: MP.M.LockBeat.total), LockFrame())
    }

    func testRibbonAndFirstBookSettle() {
        XCTAssertEqual(RibbonMotion.frame(at: 0).length, 0)
        XCTAssertEqual(RibbonMotion.frame(at: MP.M.RibbonBeat.total), RibbonFrame())
        XCTAssertEqual(LandingMotion.frame(at: 0).opacity, 0)
        XCTAssertLessThan(LandingMotion.frame(at: MP.M.FirstBookBeat.start).lift, 0)
        XCTAssertEqual(LandingMotion.frame(at: MP.M.FirstBookBeat.total), LandingFrame())
    }

    // MARK: - 3. aşama

    func testStickerAndPinStayUnderTwoAndAHalfSeconds() {
        XCTAssertLessThanOrEqual(MP.M.StickBeat.total, 2.5)
        XCTAssertLessThanOrEqual(MP.M.PinBeat.total, 2.5)
        XCTAssertLessThan(MP.M.CoverOpenBeat.day, MP.M.CoverOpenBeat.evening)
    }

    func testStickerAndPinLandOnTheHit() {
        XCTAssertEqual(StickMotion.frame(at: MP.M.StickBeat.hit).lift, 0)
        XCTAssertLessThan(StickMotion.frame(at: MP.M.StickBeat.start).lift, 0)
        XCTAssertEqual(StickMotion.frame(at: MP.M.StickBeat.total), StickFrame())
        XCTAssertEqual(PinMotion.frame(at: MP.M.PinBeat.hit).lift, 0, accuracy: 0.001)
        XCTAssertEqual(PinMotion.frame(at: 0).color, 0)
        XCTAssertEqual(PinMotion.frame(at: MP.M.PinBeat.total), PinFrame())
    }

    func testOpenedCoverLeavesThePageClear() {
        XCTAssertEqual(CoverOpenMotion.frame(at: 0).turn, 0)
        XCTAssertEqual(CoverOpenMotion.frame(at: 0).opacity, 1)
        XCTAssertEqual(CoverOpenMotion.frame(at: 1).opacity, 0)
    }

    /// Kıvrım çizgisi yerinde kalır; sayfa düz başlar ve düz biter.
    func testPageTipLagsOnlyOnTheWay() {
        typealias Page = MagicPaperPageTurnConfiguration
        XCTAssertEqual(Page.tipLag(at: 0, foldX: 300, forward: true), .identity)
        let mid = Page.tipLag(at: 0.5, foldX: 100, forward: true)
        XCTAssertEqual(CGPoint(x: 100, y: 40).applying(mid).y, 40, accuracy: 0.001)
        XCTAssertGreaterThan(CGPoint(x: 200, y: 40).applying(mid).y, 40)
        XCTAssertGreaterThan(Page.castShadowWidth(at: 0.5), Page.castShadowWidth(at: 0))
    }
}
